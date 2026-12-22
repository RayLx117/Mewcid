class_name CatMind
extends Node
## What the cat does: gets an idea, thinks it over, then makes, plays, acts, visits, remembers or
## sleeps. Its feelings (feelings.gd) choose between these, and everything that happens feeds back into them.
##
## Everything runs from tick(), so automatic checks can run hours of it in seconds.

const SPEED := 1.3
const STEP := 0.05            # seconds of thinking per step
const PATIENCE := 3           # times it tries to reach a place before giving up
const FURNITURE_COLORS: Array[String] = ["8a7c92", "7d6a86", "5f7a78", "a89a84", "6f8a84", "94795f", "7c6a58", "8a6a66", "6a7690"]

var pace := 1.0
var job := {}                 # what it is working on; saved with the world
var doing := "rest"
var with_pictures := true     # false in automatic checks
var rescues := 0              # times it had to be freed; should stay 0
var given_up := 0

@onready var cat: MewCat = get_parent()

var _world: World
var _player: Node3D
var _rng := RandomNumberGenerator.new()
var _timer := 2.0
var _extra := 0.0

var _route: PackedVector2Array = []
var _goal := Vector2.ZERO
var _walking := false
var _arrived := false
var _tries := 0
var _waited := 0.0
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
var abandoned := 0

var feelings: Feelings
var senses: Senses
var thought: Thought
var words: Words
var _decided := false
var _words_up := 2.6
var _side_look := Vector2(5, 0)
var in_bed := false
var _idea := {}               # what it is thinking about doing
var _old := {}                # the piece it is visiting
var _bed: Node3D
var _bedside := Vector2.ZERO
var _climb := 0.0
var _notice_timer := 0.0
var _dream_timer := 0.0
var _seat := 0           # of the computer
var _tap_timer := 0.0
var _typed := ""
var _from_seat := Transform3D.IDENTITY
var _dream := []
var _look := Feelings.new().look()


func begin(saved_job: Dictionary) -> void:
	_world = cat.get_parent().get_node("World")
	_player = _world.player
	_rng.randomize()
	feelings = _world.feelings
	senses = Senses.new(feelings)
	thought = Thought.new()
	_world.add_child(thought)
	words = Words.new()
	_world.add_child(words)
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
	shape.shape.size = Vector3(0.7, 1.9, 1.5)
	shape.position = Vector3(0, 0.95, -0.1)
	solid.add_child(shape)
	cat.add_child(solid)
	job = saved_job
	if not job.is_empty() and job.type != "drawing":
		_world.reserve(job)
		_open_site()


func use_rng_seed(value: int) -> void:
	_rng.seed = value


func use_feelings(f: Feelings) -> void:
	feelings = f
	_world.feelings = f
	senses = Senses.new(f)
	f.spoke.connect(_speak)


func _process(delta: float) -> void:
	if _world == null:
		return
	cat.pace = pace
	_extra += minf(delta, 0.1) * pace
	while _extra >= STEP:
		_extra -= STEP
		tick(STEP)
	_show(minf(delta, 0.1))


func tick(delta: float) -> void:
	feelings.live(delta, -1.0 if doing == "sleep" else (0.0 if doing in ["rest", "ponder", "visit", "revisit", "tap"] else 1.0))
	_notice_timer -= delta
	if _notice_timer <= 0.0:
		_notice_timer = 0.25
		senses.notice(0.25, cat, _player, _world.items, doing in ["work", "draw"], with_pictures)
		_look = feelings.look()
		if senses.startled:
			cat.hop = 1.0 # even a bold cat jumps
		if feelings.now.safety < -0.3 and _flight <= 0.0 and doing in ["work", "imagine"] and job.get("type") != "drawing":
			_get_away()
		elif feelings.now.safety < -0.3 and doing in ["rest", "wander", "ponder", "visit", "visit_go", "revisit", "revisit_go", "tap", "tap_go"]:
			_get_away()
	if _flight > 0.0:
		_flight -= delta / 0.9
		if _flight <= 0.0:
			_land()
	if _walking:
		_walk(delta)
		return
	if doing != "act":
		_velocity = _velocity.lerp(Vector3.ZERO, 1.0 - exp(-6.0 * delta))
	cat.position += _velocity * delta
	cat.speed = _velocity.length()
	if _flight > 0.0:
		return
	if _play:
		_play.tick(delta)
	if doing == "act":
		_act_out(delta)
	if doing == "climb_in" or doing == "climb_out":
		_climb = minf(_climb + delta / 1.3, 1.0)
		var t := smoothstep(0.0, 1.0, _climb if doing == "climb_in" else 1.0 - _climb)
		var at := _bedside.lerp(_flat(_bed.global_position), t)
		cat.position = Vector3(at.x, cat.position.y, at.y)
		cat.pose = Vector4(0.4 * minf(t * 2.0, 1.0) + sin(t * PI) * 0.15, 0, 0, 0.0)
		cat.rotation.y = lerp_angle(cat.rotation.y, _bed.global_rotation.y + PI * 0.5, 0.05)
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
		"revisit": _remember()
		"tap_go": _get_up_on_it()
		"tap_up": _be("tap", _rng.randf_range(9.0, 20.0))
		"tap": _get_down()
		"tap_down": _rest()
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
		"act_go": _be("act", _rng.randf_range(11.0, 20.0))
		"act": _stop_acting()


func _be(what: String, seconds := 0.0) -> void:
	doing = what
	_timer = seconds


func _rest() -> void:
	_be("rest", _rng.randf_range(4.0, 12.0))
	_mutter()


func _speak(text: String, tone: String) -> void:
	if with_pictures and words:
		words.say(text, tone)


## When a feeling is almost too much to hold, some of it comes out.
func _mutter() -> void:
	var now: Dictionary = feelings.now
	match feelings.mood():
		"happy": feelings.say("today is good.|la la la.", "happy", now.joy)
		"sad": feelings.say("it's a heavy day.|i don't want to.", "sad", -now.joy * 1.2)
		"frustrated": feelings.say("grr.|nothing works.|why is it like this.", "angry", -now.calm * 1.2)
		"scared": feelings.say("too loud.|too much.", "scared", -now.safety * 1.2)
		"bored": feelings.say("again. again. again.|i need something new.", "sleepy", -now.interest * 1.1)
	# Rarely, a question it has carried for a while slips out.
	if not feelings.wonders.is_empty():
		var w: Dictionary = feelings.wonders[0]
		feelings.say(w.q, "idea", 0.35 + 0.4 * _rng.randf() * clampf((feelings.age - w.born) / 900.0, 0.0, 1.0))


# --- Choosing ------------------------------------------------------------------------------

func _decide() -> void:
	if not job.is_empty():
		if feelings.now.energy < -0.75:
			_go_to_bed()
		else:
			_go_to_work()
		return
	var what := _choose()
	_last = what
	if feelings.habits.get(what, 0.0) > 0.62:
		feelings.feel("doing the same thing too often", {"interest": -0.2})
	feelings.did(what)
	match what:
		"wander":
			doing = "wander"
			var near := _here()
			if _rng.randf() < 0.5: # go and look at something it made
				var old: Dictionary = _world.items[_rng.randi() % _world.items.size()]
				near = Vector2(old.at[0], old.at[1])
			_go(_world.ground.random_place(near, 4.0, _rng))
			return
		"sleep": _go_to_bed()
		"visit":
			doing = "visit_go"
			_go(_beside_you())
		"avoid": _get_away()
		"tap":
			_seat = _rng.randi() % 4
			doing = "tap_go"
			_go(_flat(_world.computer.seat(_seat, 3.5).origin))
		"revisit":
			_old = _pick_old()
			_think_of([_shape_of(_old)])
			doing = "revisit_go"
			_go(_in_front_of(_old))
		_: _ponder(what)


func _choose() -> String:
	if _world.items.is_empty():
		return "piece"
	var wishes := feelings.wishes(senses.unseen < 20.0 and senses.distance < 14.0, true)
	var sum := 0.0
	for w: float in wishes.values():
		sum += w
	var r := _rng.randf() * sum
	for what: String in wishes:
		r -= wishes[what]
		if r <= 0.0:
			return what
	return "wander"


# --- Getting ideas -------------------------------------------------------------------------

## It stops, tilts its head, and a blurry shape forms above it.
func _ponder(what: String) -> void:
	_idea = {"what": what}
	var shapes := []
	match what:
		"piece", "drawing":
			var pick := feelings.pick_subject(_rng, _world.names_made(4))
			_idea.recipe = StarterDesigns.varied(_rng, [], pick[0])
			_idea.why = pick[2]
			shapes = [_shape(_idea.recipe)]
			if pick[1] != "":
				shapes.append(_shape(_recipe_named(pick[1])))
		"play":
			_idea.try = _pick_experiment()
			shapes = [_sign(_idea.try[0])]
		"act":
			var names := _world.names_made(8).filter(func(n: String) -> bool: return Acting.ACTS.has(n))
			if names.is_empty():
				_rest()
				return
			_idea.name = names[_rng.randi() % names.size()]
			shapes = [_shape(_recipe_named(_idea.name))]
		"furniture":
			shapes = [_sign("home")]
	_think_of(shapes)
	_decided = false
	cat.wonder = 1.0
	var long: float = _rng.randf_range(12.0, 26.0) * (1.0 + 0.3 * feelings.who.patient)
	_be("ponder", 7.0 if _world.items.is_empty() else long)


## The moment it settles on something. It looks at the idea for a bit before it acts.
func _land_on_idea() -> void:
	_decided = true
	thought.make_up_mind()
	feelings.say("oh!|yes. that.|ooh.", "idea", 0.75 * feelings.subjects[_idea.recipe.name].interest if _idea.has("recipe") else 0.0)


func _made_up_its_mind() -> void:
	if not _decided:
		_land_on_idea()
	cat.wonder = 0.0
	# Sometimes it takes another look and lets it go.
	if not _world.items.is_empty() and _rng.randf() < 0.07 - 0.05 * feelings.now.interest:
		thought.forget()
		_rest()
		return
	thought.make_up_mind()
	if _idea.has("recipe"):
		var name: String = _idea.recipe.name
		feelings.feel("it had an idea about %s" % Feelings.a(name), {"interest": 0.1 + 0.3 * feelings.subjects[name].interest})
	match _idea.what:
		"play":
			_plan_play()
			return
		"act":
			_start_act()
			return
		"furniture": _plan_furniture()
		"drawing": _plan_drawing()
		"piece": _plan_piece()
	if job.is_empty():
		_world.area_center = _world.ground.random_place(Vector2.ZERO, Ground.EXTENT * 0.7, _rng)
		thought.forget()
		_rest() # no room here; try somewhere else next time
	else:
		_go_to_work()


func _think_of(shapes: Array) -> void:
	if with_pictures:
		thought.think_of(shapes)


func _recipe_named(name: String) -> Dictionary:
	for recipe in StarterDesigns.LIST:
		if recipe.name == name:
			return recipe
	return StarterDesigns.LIST[0]


func _shape(recipe: Dictionary) -> Dictionary:
	return Thought.from_design(World.design_of(recipe), Design.colors_of(recipe)) if with_pictures else {}


func _sign(name: String) -> Dictionary:
	return Thought.from_sign(name, SoftThing.family_colors("bone", "tide")) if with_pictures else {}


func _shape_of(item: Dictionary) -> Dictionary:
	return _shape(item.recipe) if item.has("recipe") else _sign("home")


## An open question comes first; otherwise whatever it can predict least.
func _pick_experiment() -> Array:
	for w: Dictionary in feelings.wonders:
		if Play.KINDS.has(w.about) and w.about != _last_kind and _rng.randf() < 0.6:
			return [w.about, int(w.step)]
	return Play.most_curious(_world.known, _rng, _last_kind)


# --- The computer --------------------------------------------------------------------------
# It can't really use it yet (that's step 5). It just likes pressing the keys.

func _get_up_on_it() -> void:
	_typed = ""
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
	elif doing == "tap":
		_tap_timer -= delta
		if _tap_timer > 0.0 or _timer < 1.0:
			return
		var screen := _world.computer.screen
		if _typed.length() >= 9 or (_typed.length() > 3 and _rng.randf() < 0.12):
			# It waits to see what that did.
			screen.answer()
			_typed = ""
			_tap_timer = _rng.randf_range(2.2, 3.6)
			return
		# Paws press what is near, so letters come in bunches.
		var letter: String = _typed[-1] if _typed != "" and _rng.randf() < 0.35 else "ASDFJKLGHBNM"[_rng.randi() % 12]
		_typed += letter
		screen.type(letter)
		cat.tap()
		_tap_timer = _rng.randf_range(0.16, 0.34) if _rng.randf() < 0.8 else _rng.randf_range(0.5, 1.0)


func _get_down() -> void:
	cat.typing = 0.0
	_world.computer.screen.leave()
	feelings.feel("it pressed all the buttons", {"interest": 0.16, "joy": 0.08}, "I pressed the buttons on the tower for a while. I like the sound they make in my paws.|The tower never knows what I mean. I'll keep asking.|I typed something. The tower said there is no such thing. There is now.")
	_be("tap_down", 1.2)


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
	if feelings.you.missing > 0.3:
		feelings.say("you were gone.", "plain", 0.6 + 0.4 * feelings.you.missing)
	elif feelings.you.warmth < 0.2 and senses.ready_for("who are you", 3600.0):
		feelings.say("what are you, exactly?|you're very tall.", "plain", 0.8)
	_be("visit", _rng.randf_range(10.0, 22.0))


func _leave_you() -> void:
	cat.pose = Vector4.ZERO
	thought.forget()
	if _around_player(5.0):
		var who := feelings.your_name()
		var note := "I sat with %s for a while. It was nice.|%s didn't mind me sitting close.|It was quiet next to %s.|I sat with %s. Neither of us said anything." % [who, Senses._first(who), who, who]
		if feelings.you.missing > 0.3:
			note = "I missed %s. I didn't say so." % who
		elif feelings.you.warmth < 0.15:
			note = "I went to have a closer look at %s. I don't know yet." % who
		feelings.feel("it sat with you", {"company": 0.35, "joy": 0.12, "you.warmth": 0.03, "you.trust": 0.015, "you.curiosity": -0.15, "you.missing": -0.5}, note)
	_rest()


func _get_away() -> void:
	if cat.typing > 0.0:
		cat.typing = 0.0
		_world.computer.screen.leave()
	cat.wonder = 0.0
	cat.pose = Vector4.ZERO
	thought.forget()
	doing = "avoid"
	feelings.say("leave me alone." if feelings.you.hurt > 0.4 else "too close.", "angry" if feelings.you.hurt > 0.4 else "scared", maxf(feelings.you.hurt * 1.4, -feelings.now.safety * 1.3))
	var away := (_here() - _flat(_player.position)).normalized()
	_go(_world.ground.random_place(_here() + away * 7.0, 2.5, _rng))


func _pick_old() -> Dictionary:
	var best: Dictionary = _world.items[0]
	var top := -1.0
	for item in _world.items:
		var pull: float = _rng.randf() * (0.5 + item.fondness + (0.5 if item.get("score", 0.5) < 0.3 else 0.0))
		if pull > top:
			top = pull
			best = item
	return best


func _in_front_of(item: Dictionary) -> Vector2:
	var area := World.area_of(item)
	var front := Vector2(0, -1).rotated(-int(item.turn) * PI * 0.5)
	return _world.ground.nearest_free(area.get_center() + front * (maxf(area.size.x, area.size.y) * 0.5 + 1.2))


## Standing in front of something it once made.
func _remember() -> void:
	thought.forget()
	var name := World.name_of(_old)
	if _old.type == "furniture":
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
		_old.fondness = maxf(_old.fondness - 0.1, 0.0)
		feelings.feel("%s looked worse than it remembered" % Feelings.the(name), {"pride": -0.15, "interest": 0.1},
				"I don't know what I saw in %s.|%s looked better in my head." % [Feelings.the(name), Feelings.The(name)])
	_rest()


# --- Sleeping ------------------------------------------------------------------------------

func _go_to_bed() -> void:
	thought.forget()
	_bed = null
	for solid: Node in get_tree().get_nodes_in_group("solids"):
		if solid is Furniture and solid.kind == "bed" and solid != _node:
			if _bed == null or _here().distance_to(_flat(solid.global_position)) < _here().distance_to(_flat(_bed.global_position)):
				_bed = solid
	doing = "bed_go"
	if _bed:
		_bedside = _world.ground.nearest_free(_flat(_bed.global_transform * Vector3(0, 0, 1.7)))
		_go(_bedside)
	else:
		_timer = 0.5


func _climb_in() -> void:
	if _bed == null or _here().distance_to(_bedside) > 0.5:
		_bed = null
		_fall_asleep() # right where it is
		return
	in_bed = true
	_climb = 0.0
	_be("climb_in", 1.4)


func _fall_asleep() -> void:
	feelings.asleep = true
	cat.asleep = true
	cat.pose = Vector4(0.4 if _bed else 0.0, 0, 0, 0)
	_dream_timer = 25.0
	_dream = []
	_be("sleep", clampf((0.9 - feelings.now.energy) / 0.0085, 30.0, 260.0))


## Dreams mix things it has been thinking about.
func _have_dream() -> void:
	var names := _world.names_made(12)
	if names.size() < 2:
		return
	var one: String = names[_rng.randi() % names.size()]
	var two: String = names[_rng.randi() % names.size()]
	if one == two:
		return
	_dream = [one, two]
	if with_pictures:
		var mixed := {}
		var a := _shape(_recipe_named(one))
		var b := _shape(_recipe_named(two))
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
	var note := "I slept."
	if not _dream.is_empty():
		note = "I dreamed that %s turned into %s." % [Feelings.the(_dream[0]), Feelings.a(_dream[1])]
		for name: String in _dream:
			feelings.subjects[name].interest = minf(feelings.subjects[name].interest + 0.25, 1.0)
	feelings.feel("it slept", {"calm": 0.35, "joy": 0.1, "interest": 0.15, "safety": 0.3}, note)
	if _bed:
		_climb = 0.0
		_be("climb_out", 1.4)
	else:
		_leave_bed()


func _leave_bed() -> void:
	in_bed = false
	cat.pose = Vector4.ZERO
	_rest()


func _new_job(type: String) -> Dictionary:
	return {"type": type, "at": [0.0, 0.0], "turn": 0, "care": 1.0, "fondness": _rng.randf(), "placed": 0, "seed": _rng.randi() % 1000000}


func _add_subject(item: Dictionary) -> void:
	item.recipe = _idea.recipe
	item.why = _idea.why
	item.hope = 0.7
	var colors := Design.colors_of(item.recipe)
	if colors.is_empty() or _rng.randf() < 0.2: # sometimes it makes up its own colours
		var names := SoftThing.FAMILIES.keys()
		colors = SoftThing.family_colors(names[_rng.randi() % names.size()], names[_rng.randi() % names.size()])
	item.colors = colors.map(func(c: Color) -> String: return c.to_html(false))


func _plan_piece() -> void:
	var item := _new_job("piece")
	_add_subject(item)
	var height := World.design_of(item.recipe).height()
	item.podium = snappedf(_rng.randf_range(0.4, 0.8), 0.1) if height < World.PODIUM_BELOW else 0.0
	_find_place(item)


func _plan_furniture() -> void:
	var item := _new_job("furniture")
	var kinds := ["lamp", "bench", "shelf", "stool", "blocks", "rug", "lamp", "bed"]
	item.kind = kinds[_rng.randi() % kinds.size()]
	item.color = FURNITURE_COLORS[_rng.randi() % FURNITURE_COLORS.size()]
	_find_place(item)


func _find_place(item: Dictionary) -> void:
	var avoid: Array[Vector2] = [_here(), _flat(_player.position)]
	var size := World.size_of(item)
	var spot := _world.ground.find_plot(Vector2.ONE * maxf(size.x, size.y), _world.area_center, avoid, _rng)
	if not spot.is_finite():
		return
	item.at = [spot.x, spot.y]
	item.turn = World.turn_toward(spot, _world.area_center)
	job = item
	_world.reserve(job)
	_count = 0
	_open_site()


func _plan_drawing() -> void:
	var item := _new_job("drawing")
	_add_subject(item)
	item.paper = _rng.randi() % CanvasBoard.PAPERS.size()
	job = item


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
	return Vector2(area.end.x + 0.45, area.end.y - 0.2)


func _job_colors() -> Array[Color]:
	if job.type == "furniture":
		return [Color(str(job.color)), Color(str(job.color)).lightened(0.2)]
	return World._colors(job)


func _go_to_work() -> void:
	if job.type == "drawing":
		_think_up_sketch()
		doing = "go"
		_go(_easel_front())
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
	if _site:
		_site.show_sides(_count)
	if _count >= 4:
		doing = "go"
		_go(_side(0))
		return
	var area := World.area_of(job).grow(1.0)
	var corners: Array[Vector2] = [area.end, Vector2(area.end.x, area.position.y), area.position, Vector2(area.position.x, area.end.y)]
	_go(_world.ground.nearest_free(corners[_count]))
	_count += 1


## A place to stand beside the work. 0 is in front of it.
func _side(which: int) -> Vector2:
	var area := World.area_of(job)
	var front := Vector2(0, -1).rotated(-(int(job.turn) + which) * PI * 0.5)
	var reach := absf(front.x) * area.size.x * 0.5 + absf(front.y) * area.size.y * 0.5 + 1.25
	return _world.ground.nearest_free(area.get_center() + front * reach)


func _easel() -> Node3D:
	for solid: Node in get_tree().get_nodes_in_group("solids"):
		if solid is Furniture and solid.kind == "easel":
			return solid
	return null


func _easel_front() -> Vector2:
	return _world.ground.nearest_free(_flat(_easel().global_transform * Vector3(0, 0, -1.6)))


func _begin_work() -> void:
	_count = 0
	if job.type == "drawing":
		if _sketching >= 0:
			WorkerThreadPool.wait_for_task_completion(_sketching)
			_sketching = -1
		_node = CanvasBoard.new(_sketch, int(job.paper))
		_world.add_child(_node)
		_node.global_transform = _easel().global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 1.22, -0.1))
		_node.draw_on(float(job.placed))
		_node.show_ink()
		_pause_after = _rng.randf_range(150.0, 500.0)
	else:
		if with_pictures:
			_node.visible = true
			_site.pile.set_left(1.0)
	thought.forget() # the idea moves from its head to the ground
	_be("imagine", _rng.randf_range(5.0, 9.0) if job.placed == 0 else 1.5)


func _total() -> int:
	return _node.design.order.size() if job.type == "piece" else Furniture.PARTS[job.kind].size()


## One go: send a cube (or a few, for big things) or a part to its place.
func _work() -> void:
	if _in_the_way():
		_timer = 0.5 # someone is standing where it goes; wait for them to move
		if senses.ready_for("in the way", 60.0):
			feelings.feel("you stood where it was building", {"calm": -0.22, "you.trust": -0.02}, "%s is standing right where it goes." % Senses._first(feelings.your_name()))
			feelings.say("could you move?|you're where it goes.", "plain", 0.95)
		return
	if job.placed >= _total():
		_admire()
		return
	_count += 1
	if job.type == "piece" and _count % 24 == 0: # see it from another side
		if feelings.now.energy < -0.8:
			_go_to_bed() # it will go on after a sleep
			return
		if _loses_hope():
			return
		doing = "move"
		_go(_side(_rng.randi_range(0, 3)))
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
		batch = clampi(ceili(_total() / 170.0), 1, 12)
	job.placed = mini(int(job.placed) + batch, _total())
	if job.type == "piece":
		_node.place(job.placed)
		if _site:
			_site.set_progress(_node)
	elif with_pictures:
		_node.shown_parts = job.placed
		_site.pile.set_left(1.0 - float(job.placed) / _total())
	# Mostly steady, sometimes stopping to think. Its mood sets the tempo.
	_timer = (_rng.randf_range(0.15, 0.6) if job.type == "piece" else _rng.randf_range(1.5, 3.0)) / _look.walk
	if _rng.randf() < 0.05:
		_timer += _rng.randf_range(2.0, 5.0)


func _draw(delta: float) -> void:
	var speed := 16.0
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
			feelings.say("no, no.|that's not it.|come on.", "angry", 0.35 - feelings.now.calm * 0.7)
		return false
	abandoned += 1
	feelings.say("i can't get it right.|forget it.", "sad", 0.9)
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


func _in_the_way() -> bool:
	return World.area_of(job).grow(0.35).has_point(_flat(_player.position)) and job.get("kind") != "rug"


func _admire() -> void:
	_judge()
	_be("admire", _rng.randf_range(5.0, 9.0))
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
	var next := feelings.made(name, score)
	if next != "" and _rng.randf() < 0.5:
		feelings.write("It makes me think of %s." % Feelings.a(next))


func _finish() -> void:
	if job.type == "drawing":
		_carry_drawing()
		return
	var item := job
	var node := _node
	if item.type == "furniture":
		item.placed = -1
	job = {}
	_node = null
	_world.keep(item, node)
	_rest()


## The canvas floats along beside the cat to where it will stand.
func _carry_drawing() -> void:
	var avoid: Array[Vector2] = [_here(), _flat(_player.position)]
	var spot := _world.ground.find_plot(Vector2(1.4, 1.4), _world.area_center, avoid, _rng)
	if not spot.is_finite():
		_drop_job() # nowhere to put it
		return
	job.at = [spot.x, spot.y]
	job.turn = World.turn_toward(spot, _world.area_center)
	doing = "hang"
	_go(_side(0))


func _hang() -> void:
	# Something may have changed on the way, so check once more.
	if not _world.ground.is_free(World.area_of(job)) or _in_the_way():
		_carry_drawing()
		return
	_world.reserve(job)
	var item := job
	var board: CanvasBoard = _node
	job = {}
	_node = null
	board.add_legs()
	board.position = Vector3(item.at[0], 1.225, item.at[1])
	board.rotation = Vector3(0, int(item.turn) * PI * 0.5, 0)
	_world.keep(item, board)
	_rest()


func _drop_job() -> void:
	if _node:
		_node.queue_free()
		_node = null
	job = {}
	_rest()


## It can't get there. A started piece stays as a dull ruin; anything else is dropped.
func _give_up() -> void:
	given_up += 1
	thought.forget()
	if doing in ["bed_go", "visit_go", "revisit_go", "avoid", "act_go", "tap_go"]:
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
	var item := job
	var node := _node
	job = {}
	_node = null
	_world.keep(item, node)
	_rest()


# --- Playing and wondering ------------------------------------------------------------------

func _plan_play() -> void:
	var avoid: Array[Vector2] = [_flat(_player.position)]
	var middle := Vector2.INF
	for size: float in [6.0, 5.0]:
		if not middle.is_finite():
			middle = _world.ground.find_plot(Vector2.ONE * size, _world.area_center if _rng.randf() < 0.6 else _here(), avoid, _rng)
	if not middle.is_finite():
		thought.forget()
		_rest()
		return
	var turn := World.turn_toward(middle, _world.area_center + Vector2(0.1, 0.0)) # away from the crowd
	var away := Vector2(0, -1).rotated(-turn * PI * 0.5)
	var stand := (middle - away * 2.5).snappedf(Ground.CELL)
	var idea: Array = _idea.try
	_last_kind = idea[0]
	_play = Play.new()
	_play.pretend = not with_pictures
	_play.position = Vector3(stand.x, 0, stand.y)
	_play.rotation.y = turn * PI * 0.5
	_world.add_child(_play)
	_play.setup(_rng, idea[0])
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
			feelings.say("ha! that was my job.|ha! again!", "happy", 0.85)
		else:
			feelings.feel("you knocked its toys over", {"calm": -0.4, "you.hurt": 0.14, "you.trust": -0.06}, who + " knocked it over before I could try.")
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
	_round += 1
	_surprise = Play.learn(_world.known, _play.kind, _play.step, _play.outcome())
	var answer := feelings.settle(_play.kind, _play.step)
	var happened := Play.describe(_play.kind, _play.outcome())
	if _surprise > 0.35:
		cat.hop = 1.0 # it didn't expect that at all
		feelings.say("oh!|what?|wait, what?|why did it do that?", "surprise", 0.35 + 0.6 * _surprise)
		feelings.feel("%s, which it didn't expect" % happened, {"interest": 0.45, "joy": 0.18, "calm": -0.05}, "%s! I didn't expect that.|%s! Why did it do that?|%s. I was so sure it wouldn't." % [Senses._first(happened), Senses._first(happened), Senses._first(happened)])
		var next := clampi(_play.step + (1 if _rng.randf() < 0.5 else -1), 0, Play.STEPS - 1)
		if next != _play.step:
			feelings.ask(Play.question(_play.kind, next), _play.kind, next)
	else:
		feelings.feel("%s, as it thought" % happened, {"interest": -0.06, "pride": 0.08})
		if not answer.is_empty():
			feelings.write("Now I know: %s." % happened)
	_be("react", _rng.randf_range(1.5, 3.0) + _surprise * 3.0)


func _what_next() -> void:
	var again := _surprise > 0.3
	if _round >= 5 or (not again and _round >= 2 and _rng.randf() < 0.5):
		_end_play()
		return
	# Surprised: often the very same thing again, to see if it was a fluke. Otherwise it changes something.
	var next := _play.step
	if not again or _rng.randf() < 0.55:
		next = Play.most_curious(_world.known, _rng, "", _play.kind)[1]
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


# --- Acting --------------------------------------------------------------------------------

## Pretends to be something it recently made or drew.
func _start_act() -> void:
	acting_as = _idea.name
	_act = Acting.ACTS[acting_as]
	_act_time = 0.0
	doing = "act_go"
	_go(_world.ground.random_place(_world.area_center, 5.0, _rng))


func _act_out(delta: float) -> void:
	_act_time += delta
	cat.pose = Acting.pose(_act, _act_time)
	cat.paw = _act.get("paw", 0.0)
	var turn: float = _act.get("turn", 0.0) + _act.get("weave", 0.0) * cos(_act_time * 1.7)
	var speed: float = _act.get("speed", 0.0)
	# Stay out of things: look ahead, and steer away or stop.
	var ahead := -Vector3(cat.basis.z.x, 0, cat.basis.z.z).normalized()
	if speed > 0.0:
		if not _world.ground.is_walkable(_here() + _flat(ahead) * 0.8) or _here().distance_to(_flat(_player.position) - _flat(ahead)) < 1.3:
			speed = 0.0
			turn = 1.1
	_velocity = _velocity.lerp(ahead * speed, 1.0 - exp(-4.0 * delta))
	if not _world.ground.is_walkable(_here() + _flat(_velocity) * delta * 2.0):
		_velocity = Vector3.ZERO
	cat.rotation.y += turn * delta


func _stop_acting() -> void:
	performances += 1
	thought.forget()
	var name := acting_as
	var watched := senses.sees and senses.distance < 8.0
	feelings.feel("it pretended to be %s" % Feelings.a(name), {"joy": 0.25, "interest": 0.1, "pride": 0.15 if watched else 0.0},
			"I was %s for a while.%s" % [Feelings.a(name), " %s saw." % Senses._first(feelings.your_name()) if watched else ""])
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
	_goal = to
	_tries = 0
	_start_walk()


func _start_walk(around := Vector2.INF) -> void:
	_route = _world.ground.path(_here(), _goal, around)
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
	while _route.size() > 1 and _here().distance_to(_route[0]) < 0.4:
		_route.remove_at(0)
	if _route.is_empty() or (_route.size() == 1 and _here().distance_to(_route[0]) < 0.2):
		_walking = false
		return
	var way := _route[0] - _here()
	var to_player := _flat(_player.position) - _here()
	if to_player.length() < 1.5 and to_player.normalized().dot(way.normalized()) > 0.3:
		# You're in its way: it stops and looks at you, then walks around.
		_velocity = _velocity.lerp(Vector3.ZERO, 1.0 - exp(-8.0 * delta))
		_waited += delta
		if _waited > 2.0:
			_try_again(_flat(_player.position))
	else:
		# It turns first and mostly walks the way it faces, so it never slides sideways.
		var facing := atan2(-way.x, -way.y)
		cat.rotation.y = lerp_angle(cat.rotation.y, facing, 1.0 - exp(-4.0 * delta))
		var ahead := -cat.basis.z
		var dir := Vector3(way.x, 0, way.y).normalized()
		_velocity = _velocity.lerp(dir * SPEED * _look.walk * maxf(ahead.dot(dir), 0.0) ** 2.0, 1.0 - exp(-5.0 * delta))
	cat.position += _velocity * delta
	cat.speed = _velocity.length()
	_check_timer += delta
	if _check_timer > 4.0:
		if _here().distance_to(_check_from) < 0.3 and _waited <= 0.0:
			_try_again()
		_check_timer = 0.0
		_check_from = _here()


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
	if doing == "wander" or doing == "rest" or doing == "avoid":
		_rest()
	elif _around_player():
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
	thought.follow(cat.position + Vector3(0, 2.0 if in_bed or doing == "sleep" else 2.85, 0) - Vector3(cat.basis.z.x, 0, cat.basis.z.z) * 0.55, _player.position, delta)
	# Words start over its head, or over the thought if there is one.
	var over := 1.95 if in_bed or doing == "sleep" else lerpf(2.65, 3.05, smoothstep(2.5, 5.0, senses.distance))
	_words_up = lerpf(_words_up, over + (0.6 if thought.showing else 0.0), 1.0 - exp(-3.0 * delta))
	words.place = cat.position + Vector3(0, _words_up, 0) - Vector3(cat.basis.z.x, 0, cat.basis.z.z) * 0.5
	words.advance(_player.position + Vector3(0, 1.5, 0), delta)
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
	elif doing == "revisit" and not _old.is_empty():
		look = Vector3(_old.at[0], 1.1, _old.at[1])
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
	cat.look_target = look
	# While standing at its work it turns to face it.
	if not _walking and doing in ["imagine", "work", "draw", "admire"] and _node:
		var to := _flat(_node.global_position) - _here()
		cat.rotation.y = lerp_angle(cat.rotation.y, atan2(-to.x, -to.y), 0.05)
	if not _walking and doing in ["visit", "revisit"] and look.is_finite():
		var to := _flat(look) - _here()
		cat.rotation.y = lerp_angle(cat.rotation.y, atan2(-to.x, -to.y), 0.04)
