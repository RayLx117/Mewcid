class_name YourSites
extends Node3D
## Where you put a building plan of yours, see plan_sheet.gd. What it shows stands there as a blue idea, and as long as you hold E, it
## gets built, block by block out of your hands. Let go, and it waits. Small things are kept here. Big ones are buildings like the ones
## he makes ("yours" in buildings.gd), so everybody lives with them the same way. You can lend him a hand at his own sites, too.
## A site is {"small": one of the list} or {"b": a building}.

const LONG := {"thing": 9.0, "giant": 20.0, "house": 34.0, "copy": 34.0, "building": 34.0, "his": 45.0} # seconds with your finger on it
const MOST_AT_ONCE := 240.0       # blocks a second, also for something enormous
const NEAR := 5.6                # how far away it can be: a small one. Always as far as you can put one down
const FAR := 12.0                # and a big one
const MOST := 24                 # small ones at once
const FLY := 0.4                 # seconds a block is in the air

var list: Array[Dictionary] = [] # {"sheet", "at", "turn", "step"}
var built := 0                   # how many got finished, for the checks and for them

var _world: World
var _looks: Array[Small] = []    # the same order
var _warm := 0.0                 # you get quicker while you're at it
var _due := 0.0
var _busy := {}                  # what you're building, and until when
var _heard := 0.0
var _hand := 0
var _finishing := {}             # building -> seconds since the last block
var _helped := -1e9
static var _ghost_mat: ShaderMaterial


func setup(world: World) -> void:
	_world = world


# --- Putting one down ------------------------------------------------------------------------

## A small one stands on the ground like any thing. ok: Carrying knows if there is room.
func start_small(sheet: Dictionary, spot: Vector2, turn: int) -> Dictionary:
	if list.size() >= MOST:
		return {}
	var s := {"sheet": sheet, "at": [spot.x, spot.y], "turn": turn, "step": 0}
	_put(s)
	return {"small": s}


func _put(s: Dictionary) -> void:
	list.append(s)
	_world.ground.add(area_of({"small": s}))
	var look := Small.new(s)
	_looks.append(look)
	add_child(look)


## Where a big one would stand that is put down around here, on the lines of the floor. side: where its door looks to.
func plot(sheet: Dictionary, middle: Vector2, side := PlanSheet.DOOR) -> Rect2:
	return Order._on_the_lines(middle, PlanSheet.size_of(sheet, side))


## "" if it can, or what's in the way.
func could(sheet: Dictionary, spot: Rect2, side: int, plan := {}) -> String:
	var c := spot.get_center()
	var out := Blueprint.out_of(side)
	var door := c + out * (spot.size.dot(out.abs()) * 0.5 + 0.5)
	if Town.LOBBY.intersects(spot):
		return "not in the lobby. that stays open"
	if not _world.order._plot_is_free(spot, door):
		return "something is in the way"
	if (_world.walkers() as Array).any(func(p: Vector2) -> bool: return spot.grow(0.2).has_point(p)):
		return "somebody stands there"
	if list.any(func(s: Dictionary) -> bool: return area_of({"small": s}).intersects(spot.grow(0.5))):
		return "something is in the way"
	if _world.order.reach() < c.length() - 60.0:
		return "too far away from everything"
	if not _world.buildings.could_stand(plan if not plan.is_empty() else PlanSheet.placed(sheet, c, side), []):
		return "nobody could get around it there"
	return ""


## The big one: from now on this is a place of yours.
func start_big(sheet: Dictionary, spot: Rect2, side: int) -> Dictionary:
	if _world.buildings.list.size() >= Buildings.MOST:
		return {}
	var plan := PlanSheet.placed(sheet, spot.get_center(), side)
	if could(sheet, spot, side, plan) != "":
		return {}
	var order: Order = _world.order
	var p := order._add_part(spot, "things" if plan.kind == "house" else "garden", Color(str(sheet.colors[0])), "%s had a plan." % Senses._first(_world.mind.feelings.your_name()), Vector2(plan.openings[0][0], plan.openings[0][1]))
	p.by = "you"
	p.way = true # he lays a street to every door there is, see streets.gd
	p.name = Gate.cut(sheet.kind, 22)
	var kept := sheet.duplicate()
	kept.erase("next") # that's in the building already
	var b := _world.buildings.begin(plan, {"part": int(p.id), "name": sheet.kind, "for": sheet.kind if plan.kind == "house" else "", "yours": true, "built_by": "you", "phase": "work", "sheet": kept, "turned": side})
	_dress(b)
	return {"b": b}


## Tape and cones around it, and the rest of it as an idea.
func _dress(b: Dictionary) -> void:
	var s := _world.buildings.shown(b)
	if s and s.site:
		s.site.fence_off()


# --- Finding one -----------------------------------------------------------------------------

func area_of(site: Dictionary) -> Rect2:
	if site.has("b"):
		return Blueprint.area_of(Buildings.plan_of(site.b))
	var target := PlanSheet.target_of(site.small.sheet)
	target.at = site.small.at
	target.turn = site.small.turn
	return World.area_of(target)


func _high(site: Dictionary) -> float:
	return Blueprint.height_of(Buildings.plan_of(site.b)) if site.has("b") else World.design_of(site.small.sheet.recipe).height()


func _still(site: Dictionary) -> bool:
	return site.has("small") and list.any(func(s: Dictionary) -> bool: return is_same(s, site.small)) or site.has("b") and site.b.get("phase") == "work" and site.b.has("next")


## The one you look at, or {}: with "at", the spot you look at, and "far".
func aimed(from: Vector3, along: Vector3) -> Dictionary:
	var best := {}
	var sites: Array = list.map(func(s: Dictionary) -> Dictionary: return {"small": s})
	for b in _world.buildings.list:
		if b.phase == "work" and b.has("next") and (b.has("yours") or _can_help(b)):
			sites.append({"b": b})
	for site: Dictionary in sites:
		var area := area_of(site)
		var reach := FAR if site.has("b") else NEAR
		if Vector2(from.x, from.z).distance_to(Vector2(from.x, from.z).clamp(area.position, area.end)) > reach:
			continue
		var box := AABB(Vector3(area.position.x, 0, area.position.y), Vector3(area.size.x, maxf(_high(site), 0.6), area.size.y))
		var at: Variant = from + along * 3.0 if box.has_point(from) else box.intersects_ray(from, along)
		if at is Vector3 and from.distance_to(at) <= reach + 1.0 and (best.is_empty() or from.distance_to(at) < best.far):
			best = site
			best.at = at
			best.far = from.distance_to(at)
	return best


## At one of his: only while there is enough left, so that the end of it is his.
func _can_help(b: Dictionary) -> bool:
	var s := _world.buildings.shown(b)
	return s != null and s.is_solid_for(b.next) and int(b.step) >= s.gone and s.left() > 6


## 0 to 1.
func share(site: Dictionary) -> float:
	if site.has("b"):
		var s := _world.buildings.shown(site.b)
		return float(site.b.step) / maxf(s.todo.size(), 1.0) if s else 0.0
	return float(site.small.step) / maxf(World.design_of(site.small.sheet.recipe).order.size(), 1.0)


# --- Building --------------------------------------------------------------------------------

## As long as you hold E. False if there's nothing left to do there.
func build(site: Dictionary, delta: float) -> bool:
	if site.is_empty() or not _still(site):
		return false
	_warm = minf(_warm + delta / 2.5, 1.0)
	_busy = {"site": site, "until": 1.2, "by": "you"}
	var many := _of(site)
	var quick := minf(many / float(LONG[site.small.sheet.as if site.has("small") else (site.b.sheet.as if site.b.has("yours") and site.b.get("sheet") is Dictionary else "his")]), MOST_AT_ONCE)
	_due += delta * quick * lerpf(0.4, 1.35, _warm)
	while _due >= 1.0:
		_due -= 1.0
		if not _one(site, _from_your_hand()):
			_due = 0.0
			break
	return _still(site)


func let_go() -> void:
	_warm = 0.0
	_due = 0.0


func _of(site: Dictionary) -> int:
	if site.has("b"):
		return _world.buildings.shown(site.b).todo.size()
	return World.design_of(site.small.sheet.recipe).order.size()


func _from_your_hand() -> Vector3:
	_hand = 1 - _hand
	var p := _world.player
	return p.body.hand(_hand).origin if "body" in p and p.body and p.body.is_inside_tree() else p.position + Vector3(0, 1.0, 0)


## One block more. False if there's none left, or somebody stands in the wall.
func _one(site: Dictionary, from: Vector3) -> bool:
	if site.has("small"):
		var i := _index(site.small)
		if i < 0 or int(site.small.step) >= _of(site):
			return false
		_looks[i].add_one(from)
		_sound(_looks[i].to_global(_looks[i].piece.cube_position(int(site.small.step) - 1)))
		return true
	var b: Dictionary = site.b
	var s := _world.buildings.shown(b)
	if s == null or s.left() <= (0 if b.has("yours") else 6):
		return false
	if not s.is_solid_for(b.next) and int(b.step) >= s.gone:
		if _in_a_wall(b.next):
			return false
		s.make_solid(b.next)
	if s.site and s.stage() >= 5:
		s.site.raise_crane()
	_sound(s.next_spot())
	s.do_one(from)
	if s.site:
		s.site.set_left(float(s.left()) / maxf(s.todo.size(), 1.0))
	if not b.has("yours"):
		_help_him(b)
	return true


func _sound(at: Vector3) -> void:
	if _heard <= 0.0:
		_heard = 0.075
		_world.sounds.cube(at)


## You, or something in the way of what gets solid now.
func _in_a_wall(plan: Dictionary) -> bool:
	var c := Blueprint.area_of(plan).get_center()
	var you := _world.player.position - Vector3(c.x, 0, c.y)
	return Blueprint.bodies(plan).any(func(row: Array) -> bool:
		var at := Transform3D(row[2] if row.size() > 2 else Basis(), row[0]).affine_inverse() * (you + Vector3(0, 0.9, 0))
		return AABB(-row[1] * 0.5, row[1]).grow(0.36).has_point(at))


func _index(small: Dictionary) -> int:
	for i in list.size():
		if is_same(list[i], small):
			return i
	return -1


## An animal that watches puts one on, too.
func lend_a_paw(from: Vector3) -> bool:
	return is_building() and _still(_busy.site) and _one(_busy.site, from)


func is_building() -> bool:
	return not _busy.is_empty()


## Is there something the animals would come and look at? Where is it?
func spot() -> Vector2:
	return area_of(_busy.site).get_center() if is_building() else Vector2.INF


func what() -> String:
	if not is_building():
		return ""
	return _busy.site.small.sheet.kind if _busy.site.has("small") else _busy.site.b.name


## Around the outside of it, for whoever comes.
func beside(from: Vector2) -> Vector2:
	var area := area_of(_busy.site)
	return from.clamp(area.position - Vector2.ONE * 1.6, area.end + Vector2.ONE * 1.6)


func _process(delta: float) -> void:
	_heard = maxf(_heard - delta, 0.0)
	if is_building():
		_busy.until -= delta
		if _busy.until <= 0.0:
			_busy = {}
	for i in range(list.size() - 1, -1, -1):
		var look := _looks[i]
		look.live(delta)
		if look.is_done():
			_finish_small(i)
	for b in _world.buildings.list:
		if not b.has("yours") or b.phase != "work":
			continue
		var s := _world.buildings.shown(b)
		if s and s.left() <= 0:
			_finishing[int(b.id)] = _finishing.get(int(b.id), 0.0) + delta
			if _finishing[int(b.id)] > 0.8 and (s.is_solid_for(b.next) or not _in_a_wall(b.next)):
				_finishing.erase(int(b.id))
				_finish_big(b)
				return


func _finish_small(i: int) -> void:
	var s := list[i]
	var item := PlanSheet.target_of(s.sheet)
	item.at = s.at
	item.turn = s.turn
	item.erase("id")
	item.called = true # you said what it is
	_clear(i)
	_world.reserve(item)
	var node := _world.spawn(item)
	_world.keep(item, node)
	built += 1
	var up := World.design_of(item.recipe).height()
	for k in 4: # that's it
		_world.sounds.note(Vector3(item.at[0], up, item.at[1]), {"wood": 0.6, "bright": 0.8, "low": 0, "long": 0.4}, [0, 4, 7, 12][k], 0.4, 0.4)
	if node is VoxelPiece:
		node.create_tween().set_trans(Tween.TRANS_BACK).tween_property(node, "scale", Vector3.ONE, 0.4).from(Vector3(1.06, 0.94, 1.06))


func _finish_big(b: Dictionary) -> void:
	var name: String = b.name
	for key: String in ["yours", "sheet", "turned"]: # from now on it's a building like any other, only that you built it
		b.erase(key)
	_world.buildings.complete(b)
	built += 1
	var area := Blueprint.area_of(b.plan)
	for k in 5:
		_world.sounds.note(Vector3(area.get_center().x, 2.0, area.get_center().y), {"wood": 0.5, "bright": 0.8, "low": 0, "long": 0.7}, [0, 4, 7, 12, 16][k], 0.7, 0.5)
	for m in _world.minds():
		m._with_you.you_built(b, name)
	_world.save(false)


func _help_him(b: Dictionary) -> void:
	var who := _world.friend
	if who == null or who.feelings.age - _helped < 240.0:
		return
	_helped = who.feelings.age
	who._with_you.you_help(b)


# --- Taking it back --------------------------------------------------------------------------

func _clear(i: int) -> void:
	_world.ground.remove(area_of({"small": list[i]}))
	_looks[i].queue_free()
	_looks.remove_at(i)
	list.remove_at(i)


## The plan is yours again, whatever stood of it is gone. {} if that isn't one of yours.
func take_back(site: Dictionary) -> Dictionary:
	if site.has("small") and _still(site):
		var sheet: Dictionary = site.small.sheet
		_clear(_index(site.small))
		_busy = {}
		return sheet
	if site.has("b") and site.b.has("yours") and _still(site) and site.b.get("sheet") is Dictionary:
		var b: Dictionary = site.b
		var sheet: Dictionary = b.sheet
		var side := int(b.get("turned", PlanSheet.DOOR))
		var next: Dictionary = b.next.duplicate(true)
		PlanSheet._move(next, -Blueprint.area_of(next).get_center())
		sheet.next = next
		if sheet.as != "copy": # its door looks where it did when it was printed
			sheet.next = PlanSheet.placed(sheet, Vector2.ZERO, posmod(PlanSheet.DOOR * 2 - side, 4))
		var p := _world.order.part(int(b.get("part", -1)))
		_world.buildings.give_up(b)
		if not p.is_empty():
			_world.order._drop(p)
		_busy = {}
		return sheet
	return {}


# --- Saving ----------------------------------------------------------------------------------

func to_data() -> Array:
	return list.map(func(s: Dictionary) -> Dictionary: return s.duplicate())


func from_data(d: Variant) -> void:
	for s: Variant in d if d is Array else []:
		if not s is Dictionary or not s.get("sheet") is Dictionary or not PlanSheet.is_sound(s.sheet) or s.sheet.as != "thing" or not s.get("at") is Array or s.at.size() != 2:
			continue
		if not s.at.all(func(v: Variant) -> bool: return (v is float or v is int) and is_finite(v)) or not (s.get("turn") is float or s.get("turn") is int) or not (s.get("step") is float or s.get("step") is int) or list.size() >= MOST:
			continue
		s.turn = posmod(int(s.turn), 4)
		s.step = clampi(int(s.step), 0, World.design_of(s.sheet.recipe).order.size())
		_put(s)
	for b in _world.buildings.list:
		if b.has("yours") and b.phase == "work":
			_dress(b)


## The blue idea of something: the same light for all of them.
static func blue() -> ShaderMaterial:
	if _ghost_mat == null:
		_ghost_mat = ShaderMaterial.new()
		_ghost_mat.shader = preload("res://shaders/blueprint.gdshader")
	return _ghost_mat


# --- A small one -----------------------------------------------------------------------------

class Small extends Node3D:
	var piece: VoxelPiece
	var _s: Dictionary
	var _idea := MeshInstance3D.new()
	var _air: Array = []         # [box, cube, from where, how far]
	var _paper: Node3D

	func _init(s: Dictionary) -> void:
		_s = s
		position = Vector3(s.at[0], 0, s.at[1])
		rotation.y = int(s.turn) * PI * 0.5
		var design := World.design_of(s.sheet.recipe)
		piece = VoxelPiece.new(design, PlanSheet.colors_of(s.sheet), int(s.sheet.seed))
		piece.placed = int(s.step)
		add_child(piece)
		_idea.mesh = Carrying._ghost_of(PlanSheet.target_of(s.sheet))
		_idea.material_override = YourSites.blue()
		_idea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_idea)
		_paper = PlanSheet.sheet(PlanSheet.drawn(s.sheet), 0.5) # it lies in front of it
		_paper.rotation = Vector3(PI * 0.5, 0, 0)
		_paper.position = Vector3(0, 0.02, -design.footprint().y * 0.5 - 0.12)
		add_child(_paper)

	func add_one(from: Vector3) -> void:
		var i := int(_s.step)
		_s.step = i + 1
		if VoxelPiece.skip_meshes:
			piece.place(i + 1)
			return
		var box := Buildings.Site.box(self, to_local(from), Vector3.ONE * piece.design.cube, piece.cube_color(i))
		_air.append([box, i, to_local(from), 0.0])

	func live(delta: float) -> void:
		var there := piece.placed
		for row: Array in _air.duplicate():
			row[3] += delta / YourSites.FLY
			var t := smoothstep(0.0, 1.0, minf(row[3], 1.0))
			row[0].position = (row[2] as Vector3).lerp(piece.cube_position(row[1]), t) + Vector3(0, sin(t * PI) * 0.35, 0)
			row[0].rotation = Vector3(1, 2, 0.6) * (1.0 - t) * 2.5
			if row[3] >= 1.0:
				there = maxi(there, row[1] + 1)
				row[0].queue_free()
				_air.erase(row)
		if there != piece.placed:
			piece.place(there)

	func is_done() -> bool:
		return piece.placed >= piece.design.order.size()
