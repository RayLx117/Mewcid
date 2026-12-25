class_name Town
extends RefCounted
## The raccoon sees the world from above, like a plan of a city: where a street should run, what faces what, where a green
## is missing. Every new place is put where that plan likes it, whoever asked for it. The plan is part of his manner, so what
## he reads about cities changes it.

const LAYOUTS := ["avenue", "grid", "rings", "village"]
const T := Halls.TILE
const LOBBY := Rect2(-12.495, -12.24, 25.5, 25.5) # around the computer: ways and small things, nothing else
const STREET := [2, 3, 4]      # tiles between two fronts


static func layout_of(world: World) -> String:
	return world.friend.architect.manner.get("layout", "") if world.friend and not world.friend.architect.manner.is_empty() else ""


## Where the door of a new place belongs: toward the street, or toward the middle.
static func door_of(world: World, spot: Rect2) -> Vector2:
	var c := spot.get_center()
	var inward := Vector2(-signf(c.x), 0) if absf(c.x) >= absf(c.y) else Vector2(0, -signf(c.y))
	if layout_of(world) == "avenue": # the four long ways out of the middle are the main streets
		var lane := Halls.LANE
		var off := Vector2(maxf(lane.position.x - spot.end.x, spot.position.x - lane.end.x), maxf(lane.position.y - spot.end.y, spot.position.y - lane.end.y))
		if minf(off.x, off.y) < 0.0 or minf(off.x, off.y) < 5.0 * T: # beside one of them
			inward = Vector2(-signf(c.x), 0) if off.x < off.y and off.x > 0.0 or off.y <= 0.0 else Vector2(0, -signf(c.y))
	return c + inward * (spot.size * 0.5 + Vector2.ONE * 0.5)


## How well a place would lie there. About -2 to 3.
static func fits(world: World, parts: Array[Dictionary], spot: Rect2, door: Vector2, green := false) -> float:
	var how := layout_of(world)
	if how == "":
		return 0.0
	var c := spot.get_center()
	var out := (door - c).normalized().round()
	var good := 0.0
	var row := 0.0
	var across := 0.0
	var tight := 0.0
	var houses: Array[float] = []
	var greens := INF
	for p in parts:
		var r := Order.area(p)
		var far := r.get_center().distance_to(c)
		if p.kind == "garden":
			greens = minf(greens, far)
		elif p.kind == "things":
			houses.append(far)
		if far > 34.0:
			continue
		var his := (Order.door(p) - r.get_center()).normalized().round()
		var side := out.orthogonal().abs()
		var gap := maxf(maxf(r.position.x - spot.end.x, spot.position.x - r.end.x), maxf(r.position.y - spot.end.y, spot.position.y - r.end.y))
		if gap < 1.9 * T: # no room for a street
			tight = 1.0
		if his == out: # the same front line, side by side
			var line := absf((Order.door(p) - door).dot(out))
			var beside := absf((r.get_center() - c).dot(side)) - (r.size + spot.size).dot(side) * 0.5
			if line < 0.1 and beside > 0.0 and beside < 4.6 * T:
				row = 1.0
		elif his == -out and (r.get_center() - c).dot(out) > 0.0: # face to face over a street
			var wide := (Order.door(p) - door).dot(out)
			var shift := absf((r.get_center() - c).dot(side))
			if wide > 1.2 * T and wide < 5.0 * T:
				across = maxf(across, 1.0 - shift / 8.0)
	good += 0.9 * row + 0.9 * across - 0.6 * tight
	match how:
		"avenue":
			var lane := Halls.LANE
			var off := minf(maxf(lane.position.x - spot.end.x, spot.position.x - lane.end.x), maxf(lane.position.y - spot.end.y, spot.position.y - lane.end.y))
			good += 1.5 * exp(-maxf(off - T, 0.0) / 5.0)
		"rings": good += 0.9 * cos((c.length() - 21.0) / 15.0 * TAU)
		"grid": good += 0.45 * (cos((spot.position.x - Halls.LANE.end.x - T) / (10.0 * T) * TAU) + cos((spot.position.y - Halls.LANE.end.y - T) / (10.0 * T) * TAU))
		"village":
			if is_finite(greens):
				good += 1.4 * exp(-maxf(greens - 15.0, 0.0) / 6.0)
	if green: # it belongs where people live, and not beside another one
		houses.sort()
		var near := 0.0
		for i in mini(houses.size(), 4):
			near += houses[i] / mini(houses.size(), 4)
		good += 1.6 - near / 14.0 - (1.6 if greens < 26.0 else 0.0)
	return good


## A spot worth looking at: in line with one that is there, or across the street from it. The middle of it, or INF.
static func idea(world: World, parts: Array[Dictionary], size: Vector2, rng: RandomNumberGenerator) -> Vector2:
	var how := layout_of(world)
	if how == "" or parts.is_empty():
		return Vector2.INF
	if how == "avenue" and rng.randf() < 0.4: # right beside one of the long ways
		var lane := Halls.LANE
		var along := rng.randf_range(14.0, 42.0) * (1.0 if rng.randf() < 0.5 else -1.0)
		if rng.randf() < 0.5:
			return Vector2(lane.end.x + T + size.x * 0.5 if rng.randf() < 0.5 else lane.position.x - T - size.x * 0.5, along)
		return Vector2(along, lane.end.y + T + size.y * 0.5 if rng.randf() < 0.5 else lane.position.y - T - size.y * 0.5)
	var p := parts[rng.randi() % parts.size()]
	var r := Order.area(p)
	var out := (Order.door(p) - r.get_center()).normalized().round()
	var gap: float = STREET[rng.randi() % STREET.size()] * T
	if rng.randf() < 0.55: # beside it, with the same front
		var side := out.orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
		var front := r.get_center() + out * r.size.dot(out.abs()) * 0.5
		return front + side * ((r.size + size).dot(side.abs()) * 0.5 + gap) - out * size.dot(out.abs()) * 0.5
	return r.get_center() + out * ((r.size + size).dot(out.abs()) * 0.5 + maxf(gap, 3.0 * T))


# --- The model on his table ----------------------------------------------------------------

## The whole city, small enough for a table in his workshop. What he builds shows up on it, and what he only thinks of glows.
class Model extends Node3D:
	const WIDE := 2.3
	const HIGH := 0.72
	var _world: World
	var _all: MultiMeshInstance3D
	var _wait := 0.0
	var _was := ""
	var _idea: MeshInstance3D
	var _time := 0.0

	func _init(world: World) -> void:
		_world = world
		var wood := Color("8d7258")
		Buildings.Site.box(self, Vector3(0, HIGH - 0.05, 0), Vector3(WIDE, 0.1, WIDE), wood)
		Buildings.Site.box(self, Vector3(0, HIGH + 0.01, 0), Vector3(WIDE - 0.1, 0.02, WIDE - 0.1), Color("3a4152"))
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				Buildings.Site.box(self, Vector3(x, 0, z) * (WIDE * 0.5 - 0.12) + Vector3(0, HIGH * 0.5 - 0.05, 0), Vector3(0.12, HIGH - 0.1, 0.12), wood.darkened(0.15))
		_all = MultiMeshInstance3D.new()
		_all.material_override = preload("res://scenes/building.tres")
		_all.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_all.layers = 1 | 16
		_all.position.y = HIGH + 0.02
		add_child(_all)
		_idea = Buildings.Site.box(self, Vector3.ZERO, Vector3.ONE * 0.1, Color("9fd4ff"), 1.0)
		_idea.visible = false

	func scale_now() -> float:
		var reach := 24.0
		for p in _world.order.parts:
			var r := Order.area(p)
			reach = maxf(reach, maxf(maxf(absf(r.position.x), absf(r.end.x)), maxf(absf(r.position.y), absf(r.end.y))))
		return (WIDE - 0.2) * 0.5 / reach

	func _process(delta: float) -> void:
		_time += delta
		if _idea.visible:
			_idea.set_instance_shader_parameter("lamp", 0.55 + 0.45 * sin(_time * 3.0))
		_wait -= delta
		if _wait > 0.0 or global_position.distance_to(_world.viewer()) > 45.0:
			return
		_wait = 3.0
		var now := "%d" % _world.halls.list.size()
		for b in _world.buildings.list:
			now += "%d%s%d" % [b.id, b.phase[0], hash(b.plan.get("seed", 0))]
		if now != _was:
			_was = now
			_make()

	func _make() -> void:
		var k := scale_now()
		var rows := []
		var put := func(r: Rect2, low: float, high: float, c: Color, lamp := 0.0) -> void:
			var m := r.get_center()
			Blueprint._add(rows, 0, Vector3(m.x, (low + high) * 0.5, m.y) * k, Vector3(r.size.x, maxf(high - low, 0.01), r.size.y) * k, c, 0.8, lamp)
		put.call(Rect2(0, 0, 0, 0).grow(1.4), 0.0, 6.0, Color("596075"))
		put.call(Rect2(0, 0, 0, 0).grow(1.6), 6.0, 7.0, Color("a8c8ff"), 1.0)
		for h in _world.halls.list:
			for r in Halls._rects(h):
				put.call(r, 0.0, 0.25, Color(str(h.colors[0])) if h.get("colors") is Array and not h.colors.is_empty() else Color("7c6a5a"))
		for r in Streets.all(_world):
			put.call(r, 0.0, 0.15, Color("8e8b93"))
		for p in _world.order.parts:
			if _world.buildings.of_part(int(p.id)).is_empty():
				put.call(Order.area(p), 0.0, 0.2, Color("6c7488"))
		_idea.visible = false
		for b in _world.buildings.list:
			var plan := Buildings.plan_of(b)
			var area := Blueprint.area_of(plan)
			if b.phase != "done": # it glows until it's real
				_idea.visible = true
				_idea.mesh.size = Vector3(area.size.x, 4.0, area.size.y) * k
				_idea.position = Vector3(area.get_center().x, 2.0, area.get_center().y) * k + Vector3(0, HIGH + 0.02, 0)
				_idea.set_instance_shader_parameter("half_size", _idea.mesh.size * 0.5)
				continue
			var colors: Array = plan.manner.colors.map(func(c: Variant) -> Color: return Manner.quiet(Color(str(c))))
			match plan.kind:
				"house" when plan.has("bent"):
					for i in 6:
						var f := Grown._wide_at(plan.bent, plan.bent.tall * (i + 0.5) / 6.0)
						put.call(Rect2(area.get_center() - area.size * 0.5 * f, area.size * f), plan.bent.tall * i / 6.0, plan.bent.tall * (i + 1) / 6.0, colors[0].lerp(colors[2], i / 5.0))
				"house":
					var high := Blueprint.height_of(plan)
					put.call(area, 0.0, high, colors[0])
					match plan.manner.roof:
						"flat", "open", "butterfly": put.call(area.grow(0.3), high, high + 0.4, colors[2])
						_:
							for i in 3:
								put.call(area.grow(0.3 - i * minf(area.size.x, area.size.y) * 0.16), high + i * 0.8, high + i * 0.8 + 0.8, colors[2])
					match plan.get("top", ""):
						"clock": put.call(Rect2(area.get_center(), Vector2.ZERO).grow(1.4), high, high + 5.5, colors[1])
						"turrets":
							for q: Vector2 in [area.position, area.end, Vector2(area.position.x, area.end.y), Vector2(area.end.x, area.position.y)]:
								put.call(Rect2(q, Vector2.ZERO).grow(0.8), 0.0, high + 2.2, colors[1])
				"garden":
					put.call(area, 0.0, 0.3, Color.from_ok_hsl(0.35, 0.4, 0.5) if not plan.style in ["square", "zen"] else Color("b9b2a6"))
					if plan.has("work"):
						for row: Array in Monument.bodies(plan.work):
							if row[1] <= 0.0:
								continue
							put.call(Rect2(area.get_center() + row[0].position, row[0].size), 0.3, plan.work.tall, Color(plan.work.colors[0]) if plan.work.has("colors") else colors[1])
					for t: Array in Garden.layout(plan).trees:
						put.call(Rect2(area.get_center() + t[0], Vector2.ZERO).grow(0.9), 0.3, 3.0, Color.from_ok_hsl(0.34, 0.45, 0.42))
				"street":
					for q: Array in plan.posts:
						put.call(Rect2(q[0], q[1], 0, 0).grow(0.8), 0.15, 2.4, Color.from_ok_hsl(0.34, 0.45, 0.42) if int(q[2]) == Streets.TREE else Blueprint.GLOW, 0.8 if int(q[2]) == Streets.LAMP else 0.0)
				"mega":
					var form := Mega.form_of(plan)
					var c := area.get_center()
					for h in form.hubs:
						put.call(Rect2(c + h.at, Vector2.ZERO).grow(h.a0), 0.0, h.high, colors[0])
					for d in form.decks:
						put.call(Rect2(c + form.hubs[d.hub].at + d.off, Vector2.ZERO).grow(d.out * 0.8), d.y - 0.8, d.y + 1.4, colors[1])
					for w in form.ways:
						if w.kind in ["ring", "bridge"]:
							for q: Vector3 in w.pts:
								put.call(Rect2(c + Vector2(q.x, q.z), Vector2.ZERO).grow(1.6), q.y - 0.4, q.y + 0.6, colors[2])
				"raised":
					for f: Array in Raised.from_afar(plan):
						put.call(f[0], f[1], f[2], colors[f[3]])
				"measured":
					for f: Array in Measured.from_afar(plan):
						put.call(f[0], f[1], f[2], colors[f[3]])
				"arcade":
					for f: Array in Blueprint.arches(plan):
						put.call(Rect2(f[0], Vector2.ZERO).grow(0.7), 0.25, 2.6, colors[1])
		_all.multimesh = Buildings.Shown._multimesh(rows)
