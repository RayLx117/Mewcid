class_name CatMind
extends Node
## What the cat does. For now: strolls, rests, builds, draws and furnishes, choosing at random.
## Feelings (step 3) and ideas from the internet (step 4) will steer these choices.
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


func begin(saved_job: Dictionary) -> void:
	_world = cat.get_parent().get_node("World")
	_player = _world.player
	_rng.randomize()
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


func _process(delta: float) -> void:
	if _world == null:
		return
	cat.pace = pace
	_extra += minf(delta, 0.1) * pace
	while _extra >= STEP:
		_extra -= STEP
		tick(STEP)
	_show(_extra)


func tick(delta: float) -> void:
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
	if doing == "draw" and _timer <= 0.0:
		_draw(delta)
		return
	_timer -= delta
	if _timer <= 0.0:
		_next()


func _next() -> void:
	match doing:
		"rest": _decide()
		"wander": _rest()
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


# --- Choosing ------------------------------------------------------------------------------

func _decide() -> void:
	if not job.is_empty():
		_go_to_work()
		return
	var what := _choose()
	_last = what
	match what:
		"wander":
			doing = "wander"
			var near := _here()
			if _rng.randf() < 0.5: # go and look at something it made
				var old: Dictionary = _world.items[_rng.randi() % _world.items.size()]
				near = Vector2(old.at[0], old.at[1])
			_go(_world.ground.random_place(near, 4.0, _rng))
			return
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
		_rest() # no room here; try somewhere else next time
	else:
		_go_to_work()


## Weighted by nothing but variety for now; feelings will change these numbers.
func _choose() -> String:
	if _world.items.is_empty():
		return "piece"
	var chances := {"wander": 3.0, "piece": 2.2, "drawing": 1.9, "furniture": 1.0, "play": 2.0, "act": 1.5}
	if chances.has(_last):
		chances[_last] *= 0.12
	var sum := 0.0
	for c: float in chances.values():
		sum += c
	var r := _rng.randf() * sum
	for what: String in chances:
		r -= chances[what]
		if r <= 0.0:
			return what
	return "wander"


func _new_job(type: String) -> Dictionary:
	return {"type": type, "at": [0.0, 0.0], "turn": 0, "care": 1.0, "fondness": _rng.randf(), "placed": 0, "seed": _rng.randi() % 1000000}


func _add_subject(item: Dictionary) -> void:
	item.recipe = StarterDesigns.varied(_rng, _world.names_made(9))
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
	_be("imagine", _rng.randf_range(5.0, 9.0) if job.placed == 0 else 1.5)


func _total() -> int:
	return _node.design.order.size() if job.type == "piece" else Furniture.PARTS[job.kind].size()


## One go: send a cube (or a few, for big things) or a part to its place.
func _work() -> void:
	if _in_the_way():
		_timer = 0.5 # someone is standing where it goes; wait for them to move
		return
	if job.placed >= _total():
		_admire()
		return
	_count += 1
	if job.type == "piece" and _count % 24 == 0: # see it from another side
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
	# Mostly steady, sometimes stopping to think.
	_timer = _rng.randf_range(0.15, 0.6) if job.type == "piece" else _rng.randf_range(1.5, 3.0)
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
		_pause_after = _rng.randf_range(80.0, 450.0)
		_timer = _rng.randf_range(1.0, 4.5)


func _in_the_way() -> bool:
	return World.area_of(job).grow(0.35).has_point(_flat(_player.position)) and job.get("kind") != "rug"


func _admire() -> void:
	cat.hop = 1.0
	_be("admire", _rng.randf_range(5.0, 9.0))
	if _site:
		_site.finish()
		_site = null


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
		job.care = 0.12
		var item := job
		var node := _node
		job = {}
		_node = null
		_world.keep(item, node)
		_rest()
	elif job.type == "furniture":
		_finish()
	else:
		_drop_job()


# --- Playing and wondering ------------------------------------------------------------------

func _plan_play() -> void:
	var avoid: Array[Vector2] = [_flat(_player.position)]
	var middle := Vector2.INF
	for size: float in [6.0, 5.0]:
		if not middle.is_finite():
			middle = _world.ground.find_plot(Vector2.ONE * size, _world.area_center if _rng.randf() < 0.6 else _here(), avoid, _rng)
	if not middle.is_finite():
		_rest()
		return
	var turn := World.turn_toward(middle, _world.area_center + Vector2(0.1, 0.0)) # away from the crowd
	var away := Vector2(0, -1).rotated(-turn * PI * 0.5)
	var stand := (middle - away * 2.5).snappedf(Ground.CELL)
	var idea := Play.most_curious(_world.known, _rng, _last_kind)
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
	if _surprise > 0.35:
		cat.hop = 1.0 # it didn't expect that at all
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
	_rest()


# --- Acting --------------------------------------------------------------------------------

## Pretends to be something it recently made or drew.
func _start_act() -> void:
	var names := _world.names_made(6).filter(func(n: String) -> bool: return Acting.ACTS.has(n))
	if names.is_empty():
		_rest()
		return
	acting_as = names[_rng.randi() % names.size()]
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
		_velocity = _velocity.lerp(dir * SPEED * maxf(ahead.dot(dir), 0.0) ** 2.0, 1.0 - exp(-5.0 * delta))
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
	if doing == "wander" or doing == "rest":
		_rest()
	elif _around_player():
		_walking = true # you're standing in the only way; it waits, then looks for a path again
		_blocked = 2.0
	else:
		_give_up()


func _around_player(reach := 2.0) -> bool:
	return _here().distance_to(_flat(_player.position)) < reach


# --- Showing -------------------------------------------------------------------------------

func _show(_ahead: float) -> void:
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
	elif doing == "act" and _act.get("stare", false):
		look = _player.position + Vector3(0, 1.5, 0)
	elif doing == "draw" and _node:
		look = _node.global_transform * _node.pen
	elif doing in ["imagine", "work", "admire"] and _node:
		look = _node.global_position + Vector3(0, 1.0 if job.type != "drawing" else 0.2, 0)
	if (doing == "rest" or _waited > 0.0 or (doing == "work" and _in_the_way())) and _here().distance_to(_flat(_player.position)) < 6.0:
		look = _player.position + Vector3(0, 1.5, 0)
	cat.look_target = look
	# While standing at its work it turns to face it.
	if not _walking and doing in ["imagine", "work", "draw", "admire"] and _node:
		var to := _flat(_node.global_position) - _here()
		cat.rotation.y = lerp_angle(cat.rotation.y, atan2(-to.x, -to.y), 0.05)
