class_name World
extends Node3D
## Everything the cat has made: remembers it, shows it, and saves it.

signal somebody_said(who: String, text: String)

const VERSION := 1
const SAVE_EVERY := 30.0
const BACKUPS := 3
const PODIUM_BELOW := 1.7 # pieces shorter than this get a podium

## Automatic checks use their own folder, so they never touch a real world.
static var folder := "user://world"

var ground := Ground.new()
var items: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var style := {}
var buildings := Buildings.new() # what the raccoon builds
var festoons := Festoons.new() # lights for special days
var sites := YourSites.new() # and where you do
var printer := Printer.new() # at a corner of the computer
var halls := Halls.new()   # the ways between places, and what lies on them
var order: Order          # which parts the world has, and what goes where
var tiles := Tiles.new()  # what of it is shown
var stacks := Stacking.new(self) # what stands on something else
var riders := Riders.new(self) # and what stands on his ways, see there
var ambience := Ambience.new()
var floors := Flooring.new() # what they laid on the ground
var strain := Strain.new()
var kept: Array = []      # what it took apart, remembered in a few words each
var known := {} # what the cat has learned from its experiments, see play.gd
var feelings: Feelings
var web := Web.new()      # the real one
var beside: SideBySide    # what goes on between those who use it
var brain := Brain.new()
var ask_web := AskWeb.new()        # what to say when nobody here knows
var asking: Asking             # when they need you, see there
var services := Services.new() # what has no page
var roller := Roller.new()     # a number, and whatever is behind it out there
var live := LiveNumbers.new()
var air_between := {"at": -1e6, "who": "", "text": ""} # who said something last, see remarks.gd
var visitors := Visitors.new()
var bonds := Bonds.new()     # who belongs with whom
var playing := Playing.new(self)
var wonder_about := ""    # something somebody said in passing, that one of them wants to look up
var ways := Ways.new()       # everything that could come in
var life := Life.new()
var abilities := Abilities.new() # what they asked for and somebody made possible, while the game runs
var creator := Creator.new()     # whoever does that
var mailbox := Mailbox.new() # for other programs on this computer
var presents := Presents.new() # from you
var sounds := Sounds.new()
var days := Days.new()
var trodden := Trodden.new() # where on the web they have been too often
var places_online := {}   # pages it has been to: address -> {"address", "title", "liking", "visits", "last"}
var finds := {}           # pictures it saw there, in its own squares: id -> {"recipe", "why", "liking"}
var words_read := {}      # word -> how often
var player: Node3D
var cat: MewCat
var mind: CatMind
var friend: CatMind       # the raccoon's, once he's here
var his_style := {}       # how he draws
static var alone := false # for checks that are only about the cat
static var lives_on := true # while the game is closed
var gone_for := 0.0       # hours the game was closed
var you_were := Vector3.INF # where you stood, while you aren't there
var watched_from := Vector3.INF # where the camera is, while you are only that, see watching.gd
var is_new := false        # nobody was ever here
var called := ""          # its name
var entered := true       # false: only there so that something lives behind the main menu, until you make a world of your own
var bare := true           # it began with nothing but the computer. Older worlds had a corner for the cat from the start
static var next := {}     # what the next new world is like: {"called", "most"}
var away := false         # they're living through the time you missed, see away.gd
var computer: Computer

var _by_id := {}
var _wear := {}           # Vector2i cells of floor -> how worn, 0 to 1
var _saving := -1
static var _designs := {}
var _since_save := 0.0
var _since_hung := 0.0
var _saves := 0


## Call once, after the scene is ready.
func setup(the_player: Node3D, the_cat: MewCat, the_mind: CatMind) -> void:
	player = the_player
	cat = the_cat
	mind = the_mind
	for solid: Node3D in get_tree().get_nodes_in_group("solids"):
		var area: Rect2 = solid.ground_area()
		if area.has_area():
			ground.add(area, solid is Furniture and solid.kind == "rug")
		if solid is Computer:
			computer = solid
			computer.web = web
			ground.add(Rect2(computer.position.x + 1.9, computer.position.z + 1.9, 1.05, 1.05)) # its printer
	if computer:
		for open: Rect2 in computer.open_ground():
			ground.add(open, true)
	tiles.setup(self)
	add_child(tiles)
	add_child(strain)
	web.strain = strain
	strain.buildings = func() -> int: return buildings.list.size()
	beside = SideBySide.new(self)
	web.beside = beside
	beside.shown.connect(func(_to: String) -> void:
		for w in web.pages():
			w._show_waiting())
	add_child(web)
	add_child(brain)
	services.web = web
	add_child(services)
	if Web.exists() and not Services.pretend:
		Web.fetch_the_lists(services)
	roller.services = services
	add_child(roller)
	live.setup(self)
	add_child(live)
	add_child(sounds)
	ambience.setup(self)
	add_child(ambience)
	ways.setup(self)
	add_child(ways)
	life.setup(self)
	add_child(life)
	visitors.setup(self)
	add_child(visitors)
	bonds.setup(self)
	add_child(bonds)
	abilities.setup(self)
	add_child(abilities)
	creator.setup(self)
	add_child(creator)
	ask_web.setup(web)
	add_child(ask_web)
	halls.setup(self)
	add_child(halls)
	buildings.setup(self)
	add_child(buildings)
	festoons.setup(self)
	add_child(festoons)
	sites.setup(self)
	add_child(sites)
	printer.setup(self)
	add_child(printer)
	if "floors" in player:
		player.floors = buildings.floor_at
		player.belts = buildings.push
		player.decks = buildings.machines.under
	add_child(mailbox)
	add_child(presents)
	if not _load():
		is_new = true
		_clear_the_corner()
		entered = not next.is_empty() or not Menu.first
		called = next.get("called", "")
		strain.most = next.get("most", 0)
		next = {}
		Cards.from_data(null)
		Pastime.from_data(null)
		Feast.from_data(null)
		Game.from_data(null)
		Show.from_data(null)
		Cards.scraps_from_data(null)
		Sculptor.gave_up.clear()
		rng.randomize()
		style = Sketch.random_style(rng)
		feelings = Feelings.newborn(rng)
		order = Order.newborn(self, rng)
		feelings.write("I woke up here. It's empty. I could put something in it.")
		mind.begin({})
		if not alone:
			arrive()
	if not away:
		brain.wake()
	save()


func _process(delta: float) -> void:
	floors.update(delta)
	stacks.ride()
	riders.live(delta)
	web.game_volume = sounds.volume
	if computer:
		web.sounds_from = computer.position + Vector3(0, 2.0, 0)
	_since_hung += delta
	if _since_hung > 2.0: # walls come and go
		_since_hung = 0.0
		for node: CanvasBoard in get_tree().get_nodes_in_group("canvases"):
			hang(node.get_meta("of"), node)
	_since_save += delta
	if _since_save > SAVE_EVERY:
		save(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and mind:
		save()
	elif what == NOTIFICATION_EXIT_TREE:
		_wait_for_save()


## Working out a design takes a moment, so recent ones are remembered.
static func design_of(recipe: Dictionary) -> Design:
	var key := recipe.hash()
	if not _designs.has(key):
		if _designs.size() > 40:
			_designs.clear()
		_designs[key] = Design.from_recipe(recipe)
	return _designs[key]


## A thing changes into another shape, on the same spot. The room it takes stays its own.
func change_shape(item: Dictionary, recipe: Dictionary) -> void:
	size_of(item) # the room it had
	var design := design_of(recipe)
	item.recipe = recipe
	item.colors = Design.colors_of(recipe).map(func(c: Color) -> String: return c.to_html(false))
	item.placed = design.order.size()
	item.tall = design.height() + item.podium
	tiles.refresh(item)
	stacks.after_change(item)


## Everything standing in an area, or partly in it.
func items_in(area: Rect2) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var from := Tiles.at(area.position - Vector2.ONE * 2.0)
	var to := Tiles.at(area.end + Vector2.ONE * 2.0)
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1):
			for item: Dictionary in tiles.items.get(Vector2i(x, y), []):
				if area_of(item).intersects(area, true):
					out.append(item)
	return out


## Where somebody sees all this from: your eyes, or the camera.
func viewer() -> Vector3:
	return watched_from if watched_from.is_finite() else (you_were if you_were.is_finite() and not away else player.position)


## Everyone who walks around here.
func walkers() -> Array[Vector2]:
	var out: Array[Vector2] = [Vector2(player.position.x, player.position.z), Vector2(cat.position.x, cat.position.z)]
	if friend:
		out.append(friend._here())
	return out


func other_of(who: String) -> CatMind:
	return friend if who == "cat" else mind


## Everyone who lives here.
func minds() -> Array[CatMind]:
	var out: Array[CatMind] = []
	for m: CatMind in [mind, friend]:
		if m:
			out.append(m)
	return out


## Who sits at a side of the computer, or is about to. null if none of them does.
func whoever_is_at(side: int) -> CatMind:
	for m: CatMind in [mind, friend]:
		if m and m._seat == side and m.doing in ["tap_up", "tap", "tap_down"]:
			return m
	return null


## The one you're closest to. For things that can only go to one of them.
func nearest_mind() -> CatMind:
	var you := Vector2(player.position.x, player.position.z)
	return friend if friend and friend._here().distance_to(you) < mind._here().distance_to(you) else mind


# --- The other one -------------------------------------------------------------------------

## One day someone else comes walking in: a raccoon, with a mind of his own. saved: what he was, if he was here before.
func arrive(saved := {}) -> void:
	if friend:
		return
	var body := Raccoon.new()
	body.name = "Raccoon"
	var his := CatMind.new()
	his.name = "Mind"
	his.whose = "raccoon"
	his.pace = mind.pace
	his.with_pictures = mind.with_pictures
	his.feelings = Feelings.newborn(rng)
	his.feelings.kin = "cat"
	for lean: Array in [["playful", 0.45], ["bold", 0.4], ["open", 0.35], ["tidy", -0.5], ["patient", -0.3]]:
		his.feelings.who[lean[0]] = clampf(his.feelings.who[lean[0]] + lean[1], -0.95, 0.95)
	his.feelings.from_data(saved.get("feelings"))
	his._order = Order.beside(order, "raccoon", rng)
	his._order.from_data(saved.get("order"))
	his._days = Days.new()
	his._days.from_data(saved.get("days"))
	his._ways = Ways.new()
	his._ways.setup(self)
	his._ways.from_data(saved.get("ways"))
	his._practice = Practice.new(his)
	his._practice.from_data(saved.get("pastimes"))
	his._imagining = Imagining.new(his)
	his._imagining.from_data(saved.get("repertoire"))
	his._with_you = WithYou.new(his)
	his._with_you.from_data(saved.get("you_are"))
	his._settling = Settling.new(his)
	his._settling.from_data(saved.get("settled"))
	his._feasting = Feasting.new(his)
	his._feasting.from_data(saved.get("feasts"))
	his._wanting = Wanting.new(his)
	his._wanting.from_data(saved.get("wants"))
	his.quirks.from_data(saved.get("quirks"))
	his.balance.from_data(saved.get("balance"))
	his.idea_web.from_data(saved.get("idea_web"))
	his.curious.from_data(saved.get("curious"))
	his.nerves = Nerves.new(his)
	his.nerves.from_data(saved.get("nerves"))
	his.craze.from_data(saved.get("craze"))
	his.errand.from_data(saved.get("errand"))
	his.nose.from_data(saved.get("nose"))
	his.agenda.from_data(saved.get("agenda"))
	his.other_door.from_data(saved.get("doors"))
	his.online = Online.new(his)
	his.online.from_data(saved.get("online"))
	his.architect.from_data(saved.get("builds"))
	his.petting = Petting.new(his)
	his.petting.from_data(saved.get("fur"))
	his._known = saved.known if saved.get("known") is Dictionary else {}
	his_style = saved.style if saved.get("style") is Dictionary else Sketch.random_style(rng)
	body.add_child(his)
	his.add_child(his._ways)
	var spot := Vector2.INF
	if saved.get("at") is Array and saved.at.size() == 3:
		spot = ground.nearest_free(Vector2(saved.at[0], saved.at[1]))
		body.rotation.y = saved.at[2]
	else:
		# From far off, where you aren't looking. In a new world he's nearly there already.
		var from := Vector2(viewer().x, viewer().z)
		var behind := Vector2(player.global_basis.z.x, player.global_basis.z.z).normalized()
		spot = ground.nearest_free((from + behind.rotated(rng.randf_range(-0.8, 0.8)) * 26.0).limit_length(ground.extent - 4.0) if not is_new else Vector2.from_angle(rng.randf() * TAU) * 9.0)
	body.position = Vector3(spot.x, 0, spot.y)
	get_parent().add_child(body)
	if get_parent().get("filter"):
		body.set_mask(get_parent().filter.painted_picture())
	friend = his
	his.begin(saved.job if is_sound(saved.get("job", {})) and not ground.overlaps_a_wall(area_of(saved.job)) else {})
	if saved.is_empty():
		if items.is_empty():
			his.feelings.write("I followed the light. It's a tower. There's a cat here, and nothing else. No ways, no walls. Somebody has to start.")
			feelings.feel("someone else came", {"interest": 0.4, "safety": -0.2, "company": 0.1}, "Someone is here. Small, with a black mask and busy paws. He's measuring the floor.")
		else:
			his.feelings.write("I followed the light. It's a tower. There's a cat here, and it has so many things.")
			feelings.feel("someone else came", {"interest": 0.4, "safety": -0.3, "company": 0.1}, "Someone is here. Small, with a black mask and busy paws. He's looking at my things.")
		feelings.say("hey, someone's here!|who is that?", "surprise", 0.95)


## How someone here feels.
func feelings_of(who: String) -> Feelings:
	return friend.feelings if who != "cat" and friend and friend.feelings else feelings


static func maker_of(item: Dictionary) -> String:
	return item.get("by", "cat")


func made_by(who: String) -> Array[Dictionary]:
	return items.filter(func(i: Dictionary) -> bool: return maker_of(i) == who)


func by_id(id: int) -> Dictionary:
	return _by_id.get(id, {})


## The ground a thing takes up. "turn" is in quarter turns.
static func area_of(item: Dictionary) -> Rect2:
	var size := size_of(item)
	return Rect2(spot_of(item) - size * 0.5, size)


static func size_of(item: Dictionary) -> Vector2:
	var size := Vector2.ONE
	match item.type:
		"piece":
			if not item.has("size"): # worked out once, so a big world opens quickly
				var design := design_of(item.recipe)
				item.size = [design.footprint().x, design.footprint().y]
				item.tall = design.height() + item.podium
			size = Vector2(item.size[0], item.size[1])
			if item.podium > 0.0:
				size += Vector2(0.3, 0.3)
		"drawing": size = Vector2(1.4 * CanvasBoard.big_of(item), 0.45)
		"furniture":
			var box := Furniture.box_of(item.kind)
			size = Vector2(maxf(-box.position.x, box.end.x), maxf(-box.position.z, box.end.z)) * 2.0
	return Vector2(size.y, size.x) if int(item.turn) % 2 == 1 else size


static func spot_of(item: Dictionary) -> Vector2:
	return Vector2(item.at[0], item.at[1])


## Where its node is when nothing moves it.
static func rest_of(item: Dictionary) -> Transform3D:
	var up: float = item.get("up", 0.0) + (item.podium if item.type == "piece" else (CanvasBoard.up_of(CanvasBoard.big_of(item)) if item.type == "drawing" else 0.0))
	var turned := Basis(Vector3.UP, int(item.turn) * PI * 0.5)
	if item.has("lean"): # on a slope, see Riders
		turned = Basis(Quaternion(Vector3.UP, Vector3(item.lean[0], item.lean[1], item.lean[2]).normalized())) * turned
	return Transform3D(turned, Vector3(item.at[0], up, item.at[1]))


## The middle of it, for whoever looks at it.
static func middle_of(item: Dictionary) -> Vector3:
	var low: float = item.get("podium", 0.0)
	return Vector3(item.at[0], item.get("up", 0.0) + low + (item.get("tall", low + Stacking.size_of(item).y) - low) * 0.5, item.at[1])


## Everything about where it stands, to put it back there.
static func place_of(item: Dictionary) -> Dictionary:
	var out := {"at": spot_of(item), "turn": int(item.turn), "part": int(item.get("part", -1))}
	if item.has("on"):
		out.merge({"on": int(item.on), "up": float(item.up)})
	elif item.has("way"):
		out.merge({"way": int(item.way), "up": float(item.up)})
	return out


## Which way to turn a thing at "at" so that its front looks toward a point.
static func turn_toward(at: Vector2, point: Vector2) -> int:
	var d := point - at
	return posmod(roundi(atan2(-d.x, -d.y) / (PI * 0.5)), 4)


func reserve(item: Dictionary) -> void:
	if item.has("on") or item.has("way"): # that takes no ground
		return
	ground.add(area_of(item), item.type == "furniture" and item.kind == "rug")


## Makes the thing visible. Returns the node to build on: a VoxelPiece, CanvasBoard or Furniture.
## ready: the slow parts, if they were done before by preparation().
func spawn(item: Dictionary, ready := {}) -> Node3D:
	var node: Node3D
	match item.type:
		"piece":
			var piece := VoxelPiece.new(ready.design if ready.has("design") else design_of(item.recipe), colors_of(item), int(item.seed), ready)
			piece.place(int(item.placed))
			var height: float = item.podium
			if height > 0.0:
				var podium := Solid.new()
				var size := piece.design.footprint() + Vector2(0.3, 0.3)
				if item.has("making"): # it isn't as big yet as it will be
					size = Vector2(item.size[0], item.size[1]) + Vector2(0.3, 0.3)
				podium.size = Vector3(size.x, height, size.y)
				podium.shade = 0.55
				podium.position.y = -height
				piece.add_child(podium)
				if item.has("plinth"): # made for it: a foot, and a top that reaches a little further
					for row: Array in [[0.06, 0.12, 0.2, 0], [height - 0.05, 0.1, 0.12, 0], [height * 0.5, 0.05, 0.05, 1]]:
						Buildings.Site.box(piece, Vector3(0, row[0] - height, 0), Vector3(size.x + row[2], row[1], size.y + row[2]), Color(str(item.plinth[row[3]])), 0.0, 0.85)
			node = piece
		"drawing":
			node = CanvasBoard.new(null, int(item.paper), true, ready.ink if ready.has("ink") else _ink_for(item, design_of(item.recipe)), CanvasBoard.big_of(item))
		"furniture":
			var f := Furniture.new()
			f.kind = item.kind
			f.color = Color(str(item.color))
			f.text = item.get("text", "")
			f.shown_parts = int(item.placed)
			node = f
	node.transform = rest_of(item)
	add_child(node)
	if node is CanvasBoard:
		hang(item, node)
	return node


## A big canvas hangs on the wall behind it, as soon as there is one.
func hang(item: Dictionary, node: CanvasBoard) -> void:
	node.set_meta("of", item)
	node.add_to_group("canvases")
	node.hang(buildings.wall_behind(item) if CanvasBoard.big_of(item) > 1.2 else 0.0)


## What another thread can work out before a thing is shown.
func preparation(item: Dictionary) -> Callable:
	var copy := item.duplicate()
	if item.type == "furniture" or VoxelPiece.skip_meshes:
		return func() -> Dictionary: return {}
	return func() -> Dictionary:
		var design := Design.from_recipe(copy.recipe)
		if design.problem != "":
			return {"problem": design.problem}
		if copy.type == "drawing":
			return {"ink": _ink_for(copy, design)}
		var out := VoxelPiece.prepare(design, colors_of(copy), int(copy.seed), clampi(int(copy.placed), 0, design.order.size()))
		out.design = design
		return out


## Takes a tenth of a second, so the cat works it out on another thread on its way to the easel.
func make_sketch(item: Dictionary, design: Design) -> Sketch:
	var colors := colors_of(item)
	var picture := Sketch.picture_of(design, colors, CanvasBoard.PIXELS.x, CanvasBoard.PIXELS.y)
	return Sketch.from_image(picture, colors, CanvasBoard.ink_for(int(item.paper)), item.hand.style if item.has("hand") else own_style(maker_of(item)), int(item.seed))


## Yours stays exactly as you drew it.
func _ink_for(item: Dictionary, design: Design) -> Image:
	var yours := YourHands.picture_from(item.get("picture"))
	return yours if yours else CanvasBoard.ink_of(make_sketch(item, design))


func own_style(who: String) -> Dictionary:
	return style if who == "cat" or his_style.is_empty() else his_style


## Adds something finished (or given up on) to the world.
func keep(item: Dictionary, node: Node3D) -> void:
	# Older things lose a little of its attention each time, some more than others.
	for old in items:
		old.care = maxf(old.care * lerpf(0.94, 1.0, old.fondness), 0.12 + 0.35 * old.fondness)
	_take_in(item)
	tiles.add(item, node)
	save(false)


func _take_in(item: Dictionary) -> void:
	var away := {} # what you carry keeps its number
	for one: Dictionary in pocket + loose:
		if one.has("id") and not is_same(one, item):
			away[int(one.id)] = true
	if not item.has("id") or _by_id.has(int(item.id)) or away.has(int(item.id)):
		var id := 1
		while _by_id.has(id) or away.has(id):
			id = maxi(id + 1, _by_id.size())
		item.id = id
	_by_id[int(item.id)] = item
	items.append(item)
	strain.count(items.size())


## Takes something out of the world for good. keep_node: you get what one sees of it, if there is something.
func forget(item: Dictionary, keep_node := false) -> Node3D:
	var node := tiles.remove(item, keep_node)
	Stacking.still(node)
	if item.has("on"):
		stacks.off(item)
	elif not item.has("lifted") and not item.has("way") and not riders.goes(item):
		ground.remove(area_of(item))
	riders.let_go(item)
	_by_id.erase(int(item.id))
	for i in items.size():
		if is_same(items[i], item):
			items.remove_at(i)
			break
	strain.count(items.size())
	stacks.clear(item)
	return node


## Gone, but not forgotten: a few words about it stay.
func keep_in_mind(item: Dictionary) -> void:
	kept.append({"name": name_of(item), "type": item.type, "why": item.get("why", ""), "verdict": item.get("verdict", ""), "gone": feelings.age})
	if kept.size() > 300:
		kept.pop_front()


## Lifts something off the ground, to carry it. Returns its node.
func lift(item: Dictionary) -> Node3D:
	if item.has("on"):
		stacks.off(item)
	elif not item.has("way") and not riders.goes(item):
		ground.remove(area_of(item))
	riders.let_go(item)
	var node := tiles.remove(item, true)
	Stacking.still(node)
	stacks.clear(item)
	return node if node else spawn(item)


## Puts it down somewhere else, or back.
func put_down(item: Dictionary, node: Node3D, where: Dictionary) -> void:
	item.at = [where.at.x, where.at.y]
	item.turn = where.turn
	item.part = where.part
	stands_low(item)
	var high := riders.place_on(where.at, where.up) if where.has("way") else {}
	if not high.is_empty() and riders.can_stand(item, where.at, int(where.turn), high.up):
		Riders._stand(item, high)
	elif stacks.still_goes(item, where):
		stacks.put(item, int(where.on), where.up)
	elif not ground.is_bare(area_of(item).grow(-0.05)): # you put something there while it was up
		var spot := room_for(item, where.at)
		if spot.is_finite():
			item.at = [spot.x, spot.y]
			item.part = -1
	reserve(item)
	node.transform = rest_of(item)
	tiles.add(item, node)
	riders.look_at(item)


## It isn't up on one of his ways any more.
static func stands_low(item: Dictionary) -> void:
	if item.has("way"):
		for key: String in ["way", "up", "lean"]:
			item.erase(key)


# --- What you carry ------------------------------------------------------------------------

const POCKETS := 5
const HANDY := 2.65           # metres; anything bigger stays where it is
var pocket: Array = [{}, {}, {}, {}, {}]   # what you carry, one in each place
var loose: Array[Dictionary] = [] # what is in the air because you threw it

## Furniture that is only there to be nice. A bed, a sign, a fence: somebody needs those where they are.
const MOVABLE := ["lamp", "bench", "shelf", "stool", "blocks"]

## Not everything can be picked up: only what is finished, not too big, and isn't part of the ground it stands on.
static func is_handy(item: Dictionary) -> bool:
	if item.is_empty() or ["unfinished", "making", "lifted", "map", "law", "cells", "sky", "chart"].any(func(k: String) -> bool: return item.has(k)):
		return false
	if item.type == "furniture":
		return item.kind in MOVABLE
	if item.type == "drawing":
		return CanvasBoard.big_of(item) < 1.5
	var size := size_of(item)
	return maxf(size.x, size.y) <= HANDY + (0.3 if item.podium > 0.0 else 0.0) and item.get("tall", 9.0) - item.podium <= HANDY


## Nobody has it in their paws, and nobody is in the middle of something with it.
func is_in_use(item: Dictionary) -> bool:
	if stacks.of(item).any(is_in_use): # or with what stands on it
		return true
	return abilities.runs.any(func(r: Abilities.Run) -> bool: return r.kit.thing() == int(item.id) or r.kit._held.has(int(item.id))) \
			or minds().any(func(m: CatMind) -> bool: return m.is_busy_with(item))


## Out of the world and into one of your five places. While it's there, nobody else can find it. Returns what one sees
## of it, or null.
func pocket_it(item: Dictionary, place: int) -> Node3D:
	life.changed(item)
	var node := forget(item, true)
	item.erase("lifted")
	stands_low(item)
	off_its_podium(item, node)
	pocket[place] = item
	return node


## It won't stand on a podium any more.
static func off_its_podium(item: Dictionary, node: Node3D) -> void:
	if item.type != "piece":
		return
	item.erase("size")
	item.erase("plinth")
	item.podium = 0.0
	size_of(item)
	for child in node.get_children() if node else []:
		if child is Solid:
			child.free()


## Where something you hold would stand, close to a point, or INF. yours: also in the middle of a street. They don't do that.
func room_for(item: Dictionary, at: Vector2, yours := false) -> Vector2:
	var size := size_of(item)
	if not yours: # beside it, then, if there's room
		for ring in 16:
			for i in 1 if ring == 0 else 12:
				var beside := (at + Vector2.from_angle(i * TAU / 12.0) * ring * 0.3).snappedf(0.05)
				var there := Rect2(beside - size * 0.5, size)
				if not ground.is_on_a_way(there) and ground.is_free(there, Ground.GAP - 0.2) and not walkers().any(func(p: Vector2) -> bool: return there.grow(0.36).has_point(p)) and ground.keeps_ways_open(there):
					return beside
	for ring in 14:
		for i in 1 if ring == 0 else 12:
			var spot := (at + Vector2.from_angle(i * TAU / 12.0) * ring * 0.25).snappedf(0.05)
			var area := Rect2(spot - size * 0.5, size)
			if (ground.is_bare(area, 0.2) if yours else ground.is_free(area, Ground.GAP - 0.2)) and not walkers().any(func(p: Vector2) -> bool: return area.grow(0.36).has_point(p)) and ground.keeps_ways_open(area):
				return spot
	return ground.find_plot(size, at, walkers(), rng)


## Back into the world. Returns what you see of it.
func unpocket(place: int, spot: Vector2, turn: int) -> Node3D:
	var item: Dictionary = pocket[place]
	pocket[place] = {}
	return settle_in(item, spot, turn)


## on: {"on", "up"} if it stands on something. node: what one saw of it so far, if that should stay.
func settle_in(item: Dictionary, spot: Vector2, turn: int, on := {}, node: Node3D = null) -> Node3D:
	item.at = [spot.x, spot.y]
	item.turn = turn
	var p := order.part(int(item.get("part", -1)))
	if p.is_empty() or not Order.area(p).has_point(spot):
		item.part = -1
		for other in order.parts if item.type == "furniture" else []: # it belongs to wherever it stands
			if other.kind == "things" and Order.area(other).has_point(spot):
				item.part = int(other.id)
	item.let_be = Pastime.now() + 1500.0 # you put it there. That counts for a while
	_take_in(item)
	if on.has("on"):
		stacks.put(item, int(on.on), on.up)
	elif on.has("way"):
		Riders._stand(item, on)
	reserve(item)
	if node == null:
		node = spawn(item)
	tiles.add(item, node)
	riders.look_at(item)
	var hall := halls.by_id(int(item.hall)) if item.has("hall") else {}
	if item.has("hall") and (hall.is_empty() or not halls.beside(hall).has(item)):
		item.erase("hall")
	save(false)
	return node


# --- Paths ---------------------------------------------------------------------------------

## The floor remembers where the cat walks. After a while there is a path, and it likes to use it.
func wear(p: Vector2, amount: float) -> void:
	var c := Vector2i((p / Ground.CELL).round())
	var before: float = _wear.get(c, 0.0)
	if before >= 1.0 or ground.is_paved(c):
		return
	_wear[c] = minf(before + amount, 1.0)
	if floorf(before * 8.0) != floorf(_wear[c] * 8.0):
		tiles.path_changed(c)
	if before < 0.5 and _wear[c] >= 0.5:
		ground.like_walking(c)


func lay_stone(c: Vector2i) -> void:
	ground.pave(c)
	tiles.path_changed(c)


## For showing: [place, color with alpha for how much] of every bit of path.
func path_cells(area: Rect2) -> Array:
	var out := []
	var from := Vector2i((area.position / Ground.CELL).ceil())
	var to := Vector2i((area.end / Ground.CELL).ceil())
	for x in range(from.x, to.x):
		for y in range(from.y, to.y):
			var c := Vector2i(x, y)
			if ground.is_paved(c):
				out.append([Vector2(c) * Ground.CELL, Color(0.42, 0.43, 0.54, 0.86)])
			elif _wear.get(c, 0.0) > 0.12:
				out.append([Vector2(c) * Ground.CELL, Color(0.5, 0.52, 0.66, 0.34 * _wear[c])])
	return out


# --- What it brought back from the web -----------------------------------------------------

const PLACES_KEPT := 400
const FINDS_KEPT := 40
const WORDS_KEPT := 4000

func remember_page(title: String, address: String, liking: float, who := "cat") -> void:
	var key := Surfing.page_key(address)
	var p: Dictionary = places_online.get(key, {"address": address, "title": title, "liking": liking, "visits": 0, "last": 0})
	p.visits = int(p.visits) + 1
	var of := "liking" if who == "cat" else "liking of " + who # each has its own opinion
	p[of] = snappedf(lerpf(p.get(of, liking), liking, 0.5), 0.01)
	p.last = days.today
	p["last of " + who] = days.today
	if title != "":
		p.title = title
	places_online[key] = p
	if places_online.size() > PLACES_KEPT:
		var worst := key
		for k: String in places_online:
			if places_online[k].last < days.today and places_online[k].liking < places_online[worst].liking:
				worst = k
		places_online.erase(worst if worst != key else places_online.keys()[0])


func visited_today(who := "cat") -> Dictionary:
	var out := {}
	for k: String in places_online:
		if int(places_online[k].get("last of " + who, places_online[k].last if who == "cat" else -1)) == days.today:
			out[k] = true
	return out


func loved_places(count: int, who := "cat") -> Array:
	var out := places_online.values().filter(func(p: Dictionary) -> bool: return liking_of(p, who) > 0.55)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return liking_of(a, who) > liking_of(b, who))
	return out.slice(0, count)


## Someone who has never been there may have heard of it from the other.
static func liking_of(p: Dictionary, who: String) -> float:
	return p.liking if who == "cat" else p.get("liking of " + who, p.liking * 0.6)


func address_of(title: String) -> String:
	for p: Dictionary in places_online.values():
		if p.title.replace(":", "") == title:
			return p.address
	return title


## A picture for later. Returns its id, or "" if there is nothing in it.
func keep_find(recipe: Dictionary, why: String, liking: float) -> String:
	if recipe.is_empty():
		return ""
	var id := "%d" % (Time.get_unix_time_from_system() * 1000.0)
	while finds.has(id):
		id += "b"
	finds[id] = {"recipe": recipe, "why": why, "liking": liking}
	if finds.size() > FINDS_KEPT:
		finds.erase(finds.keys()[0])
	return id


func read_words(text: String) -> void:
	for w in text.to_lower().split(" ", false):
		w = w.trim_suffix(".").trim_suffix(",")
		if w.length() < 4 or w.length() > 8 or not w.is_valid_ascii_identifier() or w.contains("_") or not Gate.kind_words(w):
			continue
		var plain := true
		for letter in w:
			plain = plain and letter >= "a" and letter <= "z"
		if plain and (words_read.has(w) or words_read.size() < WORDS_KEPT):
			words_read[w] = int(words_read.get(w, 0)) + 1


func _load_web(data: Dictionary) -> void:
	if data.get("places") is Dictionary:
		for k: String in data.places:
			var p: Variant = data.places[k]
			if p is Dictionary and p.get("address") is String and p.get("title") is String and p.get("liking") is float and p.get("visits") is float and p.get("last") is float:
				places_online[k] = p
	if data.get("finds") is Dictionary:
		for k: String in data.finds:
			var f: Variant = data.finds[k]
			if f is Dictionary and f.get("recipe") is Dictionary and f.recipe.get("name") is String and (f.recipe.get("parts") is Array or f.recipe.get("cubes") is String) and f.get("why") is String:
				finds[k] = f
	if data.get("words_read") is Dictionary:
		for w: String in data.words_read:
			if data.words_read[w] is float:
				words_read[w] = int(data.words_read[w])
	if data.get("web") is Dictionary:
		web.on = data.web.get("on") != false
		for host: Variant in data.web.get("yours", []) if data.web.get("yours") is Array else []:
			web.yours[str(host)] = true
		web.shelf.from_data(data.web.get("shelf"))
		web.tabs.from_data(data.web.get("tabs"))
		beside.from_data(data.web.get("beside"))
	if data.get("brain") is Dictionary:
		brain.on = data.brain.get("on") != false
		if Brain.MODELS.has(data.brain.get("size")):
			brain.size = data.brain.size


## What someone made last.
func names_made(count: int, who := "cat") -> Array:
	var names := []
	for item in made_by(who).slice(-count):
		if item.has("recipe"):
			names.append(item.recipe.name)
	return names


static func colors_of(item: Dictionary) -> Array[Color]:
	var out: Array[Color] = []
	for hex: Variant in item.colors:
		out.append(Color(str(hex)))
	return out


# --- Saving -------------------------------------------------------------------------------

## Copies what there is and writes it on another thread, so a big world doesn't make anything stop.
func save(wait := true) -> void:
	if not wait and _saving >= 0 and not WorkerThreadPool.is_task_completed(_saving): # still writing the last one
		_since_save = SAVE_EVERY - 2.0
		return
	_since_save = 0.0
	if mind == null:
		return
	_wait_for_save()
	var wear_now := []
	for c: Vector2i in _wear:
		if _wear[c] > 0.05:
			wear_now.append_array([c.x, c.y, snappedf(_wear[c], 0.01)])
	var stones := []
	for c in ground.paved():
		stones.append_array([c.x, c.y])
	var data := {
		"version": VERSION, "called": called, "most": strain.most, "entered": entered, "bare": bare, "items": items.map(_copy) + loose.map(func(i: Dictionary) -> Dictionary: return _copy(i).merged({"flew": true})), "style": style, "seed": rng.seed, "state": str(rng.state),
		"order": order.to_data().duplicate(true), "halls": halls.to_data(), "buildings": buildings.to_data(), "festoons": festoons.to_data(), "sites": sites.to_data(), "printer": printer.to_data(), "builds": mind.architect.to_data(), "wear": wear_now, "stones": stones, "kept": kept.duplicate(),
		"cards": Cards.mine.duplicate(true), "pastimes": Pastime.known.duplicate(true), "special_days": Feast.known.duplicate(true), "games": Game.known.duplicate(true), "played": playing.to_data(), "feasts": mind._feasting.to_data(), "does": mind._practice.to_data(), "shows": Show.known.duplicate(true), "repertoire": mind._imagining.to_data(), "you_are": mind._with_you.to_data(), "settled": mind._settling.to_data(), "fur": mind.petting.to_data(), "wants": mind._wanting.to_data(), "quirks": mind.quirks.to_data(), "balance": mind.balance.to_data(), "idea_web": mind.idea_web.to_data(), "curious": mind.curious.to_data(), "nerves": mind.nerves.to_data(), "craze": mind.craze.to_data(), "errand": mind.errand.to_data(), "nose": mind.nose.to_data(), "agenda": mind.agenda.to_data(), "roller": roller.to_data(), "trodden": trodden.to_data(), "doors": mind.other_door.to_data(), "online": mind.online.to_data(), "abilities": abilities.to_data(), "creator": creator.to_data(), "days": days.to_data().duplicate(true), "places": places_online.duplicate(true), "finds": finds.duplicate(), "words_read": words_read.duplicate(),
		"web": {"on": web.on, "yours": web.yours.keys(), "shelf": web.shelf.to_data(), "tabs": web.tabs.to_data(func(_who: String, address: String) -> bool: return web.may_go(address)), "beside": beside.to_data()}, "brain": {"on": brain.on, "size": brain.size},
		"live": live.to_data(), "visits": visitors.to_data(), "scraps": Cards.scraps.duplicate(true), "ways": ways.to_data(), "sound": sounds.volume, "music": sounds.music, "mailbox": {"on": mailbox.on, "secret": mailbox.secret}, "known": known.duplicate(true), "feelings": feelings.to_data().duplicate(true), "saved_at": Time.get_unix_time_from_system(),
		"pocket": pocket.map(_copy), "you": player.to_data() if player.has_method("to_data") else {}, "job": _copy(mind.job), "presents": presents.to_data(minds()),
		"home_at": 0.0 if bare else order.parts[0].area[0], "cat": [cat.position.x, cat.position.z, cat.rotation.y],
		"player": [player.position.x if you_were == Vector3.INF else you_were.x, player.position.z if you_were == Vector3.INF else you_were.z, player.rotation.y],
	}
	if friend:
		data.raccoon = {"at": [friend.cat.position.x, friend.cat.position.z, friend.cat.rotation.y], "job": _copy(friend.job), "style": his_style,
				"feelings": friend.feelings.to_data().duplicate(true), "order": friend._order.to_data().duplicate(true), "days": friend._days.to_data().duplicate(true),
				"pastimes": friend._practice.to_data(), "repertoire": friend._imagining.to_data(), "you_are": friend._with_you.to_data(), "settled": friend._settling.to_data(), "feasts": friend._feasting.to_data(), "fur": friend.petting.to_data(), "wants": friend._wanting.to_data(), "quirks": friend.quirks.to_data(), "balance": friend.balance.to_data(), "idea_web": friend.idea_web.to_data(), "curious": friend.curious.to_data(), "nerves": friend.nerves.to_data(), "craze": friend.craze.to_data(), "errand": friend.errand.to_data(), "nose": friend.nose.to_data(), "agenda": friend.agenda.to_data(), "doors": friend.other_door.to_data(), "online": friend.online.to_data(), "builds": friend.architect.to_data(), "ways": friend._ways.to_data(), "known": friend._known.duplicate(true)}
	var older := _saves % 20 == 0
	_saves += 1
	if wait:
		_write(data, older)
	else:
		_saving = WorkerThreadPool.add_task(_write.bind(data, older))


## Writing happens on the side while life goes on, so it gets a copy of everything that may change meanwhile.
## A recipe never does (whoever changes one makes a new one), and it is the biggest part.
static func _copy(item: Dictionary) -> Dictionary:
	var out := item.duplicate()
	for key: Variant in out:
		var v: Variant = out[key]
		if (v is Dictionary or v is Array) and not (key is String and key == "recipe"):
			out[key] = v.duplicate(true)
	return out


## The world lives in the folder of the game, so whoever takes that folder along takes the world along. One from before
## moves in (the old one stays where it is). If the folder can't be written to, nothing changes.
static func live_beside(game: String) -> bool:
	if folder != "user://world":
		return false
	var there := game.path_join("world")
	if not FileAccess.file_exists(there.path_join("world.json")):
		if DirAccess.make_dir_recursive_absolute(there) != OK:
			return false
		var trial := FileAccess.open(there.path_join("trial"), FileAccess.WRITE)
		if trial == null:
			return false
		trial.close()
		DirAccess.remove_absolute(there.path_join("trial"))
		if not _copy_all(folder, there):
			return false
	folder = there
	Sounds.folder = there.path_join("kept")
	return true


static func _copy_all(from: String, to: String) -> bool:
	if not DirAccess.dir_exists_absolute(from):
		return true
	var ok := DirAccess.make_dir_recursive_absolute(to) == OK
	for name in DirAccess.get_directories_at(from):
		ok = _copy_all(from.path_join(name), to.path_join(name)) and ok
	for name in DirAccess.get_files_at(from):
		if name != "world.json":
			ok = DirAccess.copy_absolute(from.path_join(name), to.path_join(name)) == OK and ok
	if ok and FileAccess.file_exists(from.path_join("world.json")): # last, so half a move doesn't count
		ok = DirAccess.copy_absolute(from.path_join("world.json"), to.path_join("world.json")) == OK
	return ok


func _wait_for_save() -> void:
	if _saving >= 0:
		WorkerThreadPool.wait_for_task_completion(_saving)
		_saving = -1


func _write(data: Dictionary, older: bool) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	# Write to one side first, so a crash halfway can't damage the real file.
	var fresh := folder.path_join("world.new")
	var file := FileAccess.open(fresh, FileAccess.WRITE)
	if file == null:
		push_warning("Couldn't save the world: " + error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(data))
	file.close()
	if _read(fresh).is_empty():
		push_warning("The save didn't read back properly, so the previous one was kept.")
		return
	# Keep some older copies: from the start of this visit, and every 20 saves after that.
	if older and FileAccess.file_exists(_file(0)):
		for i in range(BACKUPS, 0, -1):
			if FileAccess.file_exists(_file(i - 1)):
				DirAccess.copy_absolute(_file(i - 1), _file(i))
	DirAccess.rename_absolute(fresh, _file(0))


## A new one. The one you were in stays in the list. most: at how many things they start to replace instead of add, 0 for no end.
func start_over(name := "", most := 0) -> void:
	next = {"called": name, "most": most}
	_put_aside()
	get_tree().reload_current_scene()


## The one you are in goes to this computer's trash, with its copies. After that there's a new one nobody has been in.
func delete_this() -> void:
	next = {}
	var file := _put_aside()
	if file != "":
		throw_away(file)
	get_tree().reload_current_scene()


## All others you have, the one you were in last first: {"file", "called", "when", "things", "loves", "age"}. What is said
## about them is kept in a small file beside each: the worlds themselves can be big.
static func earlier_ones() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var form := RegEx.create_from_string("^old-(\\d{4}-\\d\\d-\\d\\d)T(\\d\\d)-(\\d\\d)-\\d\\d\\.json$") # not the copies of them
	var names := Array(DirAccess.get_files_at(folder))
	names.sort()
	names.reverse()
	for name: String in names:
		var m := form.search(name)
		if m == null:
			continue
		var beside_it := folder.path_join(name.get_basename() + ".about.json")
		var about: Variant = JSON.parse_string(FileAccess.get_file_as_string(beside_it)) if FileAccess.file_exists(beside_it) else null
		if not (about is Dictionary and about.get("called") is String and about.get("things") is float and about.get("loves") is String and about.get("age") is float):
			var json := JSON.new()
			if json.parse(FileAccess.get_file_as_string(folder.path_join(name))) != OK or not json.data is Dictionary or json.data.get("version") != VERSION or not json.data.get("items") is Array:
				continue
			about = _about(json.data)
			var file := FileAccess.open(beside_it, FileAccess.WRITE)
			if file:
				file.store_string(JSON.stringify(about))
		about.file = name
		about.when = "%s, %s:%s" % [m.get_string(1), m.get_string(2), m.get_string(3)]
		about.things = int(about.things)
		out.append(about)
	return out


static func _about(data: Dictionary) -> Dictionary:
	var f: Dictionary = data.feelings if data.get("feelings") is Dictionary else {}
	var loves := str(f.get("into", ""))
	return {"called": str(data.get("called", "")), "things": float(data.items.size()), "loves": loves if loves != "" else str(f.get("obsession", "")), "age": float(f.get("age", 0.0))}


static func in_words(things: int, loves: String, age: float) -> String:
	var out := "%d %s, %s old" % [things, "thing" if things == 1 else "things", "%d minutes" % maxi(roundi(age / 60.0), 1) if age < 5400.0 else "%d hours" % roundi(age / 3600.0)]
	return out + (". The cat can't stop thinking about %s." % Feelings.plural(loves) if loves != "" else ".")


## Into one of them. The one you were in takes its place in the list.
func go_to(old: String) -> void:
	if take_back(old):
		get_tree().reload_current_scene()


func take_back(old: String) -> bool:
	if old != old.get_file() or _read(folder.path_join(old)).is_empty():
		return false
	_put_aside()
	var about := folder.path_join(old.get_basename() + ".about.json")
	if FileAccess.file_exists(about):
		DirAccess.remove_absolute(about)
	return DirAccess.rename_absolute(folder.path_join(old), _file(0)) == OK


## Into this computer's trash, with its copies, so even that can be undone.
static func throw_away(old: String) -> void:
	if old != old.get_file() or not old.begins_with("old-") or not old.ends_with(".json"):
		return
	for name in DirAccess.get_files_at(folder):
		if name.begins_with(old.get_basename() + ".") and OS.move_to_trash(ProjectSettings.globalize_path(folder.path_join(name))) != OK: # no trash here
			DirAccess.make_dir_absolute(folder.path_join("deleted"))
			DirAccess.rename_absolute(folder.path_join(name), folder.path_join("deleted").path_join(name))


## Returns the name it has now, or "" if nobody was ever in it.
func _put_aside() -> String:
	if not entered: # nobody lived there, and nobody was ever in it
		mind = null
		for i in range(0, BACKUPS + 1):
			if FileAccess.file_exists(_file(i)):
				DirAccess.remove_absolute(_file(i))
		return ""
	save()
	mind = null # so nothing saves over the new one
	var now := Time.get_unix_time_from_datetime_string(Time.get_datetime_string_from_system())
	var stamp := ""
	while stamp == "" or FileAccess.file_exists(folder.path_join("old-%s.json" % stamp)): # never over another one
		stamp = Time.get_datetime_string_from_unix_time(now).replace(":", "-")
		now += 1
	DirAccess.rename_absolute(_file(0), folder.path_join("old-%s.json" % stamp))
	for i in range(1, BACKUPS + 1):
		if FileAccess.file_exists(_file(i)):
			DirAccess.rename_absolute(_file(i), folder.path_join("old-%s.%d.json" % [stamp, i]))
	return "old-%s.json" % stamp


func _file(copy: int) -> String:
	return folder.path_join("world.json" if copy == 0 else "world.%d.json" % copy)


func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	return json.data if json.data.get("version") == VERSION and json.data.get("items") is Array else {}


## Everything somebody here likes or has made.
static func _names_in(data: Dictionary) -> Array:
	var out := []
	for whose: Variant in [data, data.get("raccoon")]:
		if whose is Dictionary and whose.get("feelings") is Dictionary and whose.feelings.get("subjects") is Dictionary:
			out.append_array(whose.feelings.subjects.keys())
	for item: Variant in data.get("items", []):
		if item is Dictionary and item.get("recipe") is Dictionary and item.recipe.get("name") is String:
			out.append(item.recipe.name)
	return out


## Nothing stands here yet but the computer.
func _clear_the_corner() -> void:
	bare = true
	for solid: Node3D in get_tree().get_nodes_in_group("solids"):
		if solid is Computer or not solid.get_parent().name in ["Furniture", "Environment"]:
			continue
		var area: Rect2 = solid.ground_area()
		if area.has_area():
			ground.remove(area)
		solid.remove_from_group("solids")
		solid.queue_free()


func _home_as_it_was() -> void:
	var by := 8.5
	for solid: Node3D in get_tree().get_nodes_in_group("solids"):
		if solid.global_position.x < -12.0 and not solid is Computer:
			var walk_over: bool = solid is Furniture and solid.kind == "rug"
			var area: Rect2 = solid.ground_area()
			if area.has_area():
				ground.remove(area)
			solid.position.x += by
			if area.has_area():
				ground.add(solid.ground_area(), walk_over)
	order.parts[0].area[0] += by
	order.parts[0].door[0] += by


func _load() -> bool:
	for copy in BACKUPS + 1:
		var data := _read(_file(copy))
		if data.is_empty():
			if FileAccess.file_exists(_file(copy)):
				push_warning("%s is damaged; trying an older copy." % _file(copy))
				DirAccess.copy_absolute(_file(copy), _file(copy) + ".damaged")
			continue
		called = str(data.get("called", ""))
		strain.most = maxi(int(data.most), 0) if data.get("most") is float else 0
		entered = data.get("entered") != false
		is_new = not entered
		style = data.style
		gone_for = (Time.get_unix_time_from_system() - float(data.saved_at)) / 3600.0 if data.get("saved_at") is float else 0.0
		away = lives_on and gone_for > 0.5 and entered
		if away:
			mind.with_pictures = false
			VoxelPiece.skip_meshes = true
		Cards.from_data(data.get("cards"))
		Cards.still_knows(_names_in(data))
		Pastime.from_data(data.get("pastimes"))
		Feast.from_data(data.get("special_days"))
		Game.from_data(data.get("games"))
		playing.from_data(data.get("played"))
		Show.from_data(data.get("shows"))
		mind._practice = Practice.new(mind)
		mind._practice.from_data(data.get("does"))
		mind._imagining = Imagining.new(mind)
		mind._imagining.from_data(data.get("repertoire"))
		mind._with_you = WithYou.new(mind)
		mind._with_you.from_data(data.get("you_are"))
		mind._settling = Settling.new(mind)
		mind._settling.from_data(data.get("settled"))
		mind._feasting = Feasting.new(mind)
		mind._feasting.from_data(data.get("feasts"))
		mind._wanting = Wanting.new(mind)
		mind._wanting.from_data(data.get("wants"))
		mind.quirks = Quirks.new(mind)
		mind.quirks.from_data(data.get("quirks"))
		mind.balance.from_data(data.get("balance"))
		mind.idea_web.from_data(data.get("idea_web"))
		mind.curious.from_data(data.get("curious"))
		mind.nerves = Nerves.new(mind)
		mind.nerves.from_data(data.get("nerves"))
		mind.craze = Craze.new(mind)
		mind.craze.from_data(data.get("craze"))
		mind.errand.from_data(data.get("errand"))
		mind.nose.from_data(data.get("nose"))
		mind.agenda.from_data(data.get("agenda"))
		roller.from_data(data.get("roller"))
		trodden.from_data(data.get("trodden"))
		mind.other_door = OtherDoor.new(mind)
		mind.other_door.from_data(data.get("doors"))
		mind.online = Online.new(mind)
		mind.online.from_data(data.get("online"))
		mind.petting = Petting.new(mind)
		mind.petting.from_data(data.get("fur"))
		Cards.scraps_from_data(data.get("scraps"))
		ways.from_data(data.get("ways"))
		if data.get("sound") is float:
			sounds.volume = data.sound
		if data.get("music") is float:
			sounds.music = data.music
		if data.get("mailbox") is Dictionary and data.mailbox.get("secret") is String and data.mailbox.secret.length() == 24:
			mailbox.secret = data.mailbox.secret
			mailbox.on = data.mailbox.get("on") == true
		days.from_data(data.get("days"))
		_load_web(data)
		live.from_data(data.get("live"))
		visitors.from_data(data.get("visits"))
		rng.seed = int(data.seed)
		rng.state = str(data.state).to_int()
		known = data.known if data.get("known") is Dictionary else {}
		feelings = Feelings.newborn(rng)
		feelings.from_data(data.get("feelings"))
		bare = data.get("bare") == true
		if bare:
			_clear_the_corner()
		order = Order.newborn(self, rng)
		if not bare and (not data.get("home_at") is float or data.home_at > order.parts[0].area[0] + 1.0): # from when home was right beside the computer
			_home_as_it_was()
		order.from_data(data.get("order"))
		kept = data.kept if data.get("kept") is Array else []
		var worn: Array = data.wear if data.get("wear") is Array else []
		for i in range(0, worn.size() - 2, 3):
			wear(Vector2(worn[i], worn[i + 1]) * Ground.CELL, worn[i + 2])
		var stones: Array = data.stones if data.get("stones") is Array else []
		for i in range(0, stones.size() - 1, 2):
			lay_stone(Vector2i(int(stones[i]), int(stones[i + 1])))
		halls.from_data(data.get("halls"))
		for item: Variant in data.items:
			if item is Dictionary:
				item.erase("lifted") # it was in the air when the world was saved
				if item.erase("flew") and is_sound(item) and not ground.is_bare(area_of(item)): # you threw it. It comes down where there's room
					var spot := ground.find_plot(area_of(item).size, spot_of(item), [], rng)
					if spot.is_finite():
						item.at = [spot.x, spot.y]
			if is_sound(item) and (item.has("on") or item.has("way") or _has_room(item)):
				reserve(item)
				_take_in(item)
				tiles.add(item)
			else:
				push_warning("Left out something from the save that doesn't make sense: %s" % str(item).left(300))
		buildings.from_data(data.get("buildings"))
		festoons.from_data(data.get("festoons"))
		sites.from_data(data.get("sites"))
		printer.from_data(data.get("printer"))
		mind.architect.from_data(data.get("builds"))
		if player.has_method("from_data"):
			player.from_data(data.get("you"))
		if data.get("pocket") is Array:
			for i in mini(data.pocket.size(), POCKETS):
				if is_sound(data.pocket[i]) and (data.pocket[i].type == "plan" or is_handy(data.pocket[i])):
					pocket[i] = data.pocket[i]
		abilities.from_data(data.get("abilities"))
		creator.from_data(data.get("creator"))
		var home := ground.nearest_free(Vector2(data.cat[0], data.cat[1]))
		cat.position = Vector3(home.x, 0, home.y)
		cat.rotation.y = data.cat[2]
		var you := ground.nearest_free(Vector2(data.player[0], data.player[1]))
		player.position = Vector3(you.x, 0, you.y)
		player.rotation.y = data.player[2]
		_time_away(float(data.saved_at) if data.get("saved_at") is float else INF)
		if data.get("raccoon") is Dictionary and data.raccoon.get("style") is Dictionary:
			his_style = data.raccoon.style
		mind.begin(data.job if is_sound(data.job) and not ground.overlaps_a_wall(area_of(data.job)) else {})
		if data.get("raccoon") is Dictionary:
			arrive(data.raccoon)
		stacks.begin()
		riders.begin()
		presents.from_data(data.get("presents"), minds())
		return true
	return false


## Something may stand here now that didn't when the world was saved. Then it moves over.
func _has_room(item: Dictionary) -> bool:
	if not ground.overlaps_a_wall(area_of(item)):
		return true
	var spot := ground.find_plot(size_of(item), spot_of(item), [], rng)
	if spot.is_finite():
		item.at = [spot.x, spot.y]
	return spot.is_finite()


## It noticed you were gone.
func _time_away(since: float) -> void:
	# Whatever had to wait went on by itself, but nothing burned or dried up while the game was closed.
	var now := Pastime.now()
	for item in items if is_finite(since) else []:
		if item.has("making"):
			item.making.until = maxf(item.making.until, now) if item.making.until > since else item.making.until + now - since
		if item.has("needs"):
			item.needs.last = maxf(item.needs.last, minf(now - item.needs.every * 1.2, item.needs.last + now - since))
	var hours := (Time.get_unix_time_from_system() - since) / 3600.0
	if not hours > 0.5:
		return
	var much := minf(hours / 48.0, 1.0)
	var warm: float = feelings.you.warmth
	feelings.now.energy = 0.8 # it slept
	feelings.you.missing = clampf(feelings.you.missing + much * (0.2 + warm), 0.0, 1.0)
	var how_long := "a few hours" if hours < 20.0 else ("a day" if hours < 36.0 else "%d days" % roundi(hours / 24.0))
	feelings.feel("nobody came for " + how_long, {"company": -0.15 - 0.5 * much * (0.4 + warm)}, "Nobody came for %s. I had a long sleep." % how_long)


static func name_of(item: Dictionary) -> String:
	return str(item.recipe.name) if item.has("recipe") else str(item.kind)


## Checks a thing from a save (or, later, from the AI) before it is trusted.
static func is_sound(item: Variant) -> bool:
	if not item is Dictionary or not item.get("at") is Array or item.at.size() != 2:
		return false
	for key: String in ["turn", "care", "fondness", "placed"]:
		if not (item.get(key) is float or item.get(key) is int):
			return false
	if item.has("way") and (item.has("on") or not (item.way is float or item.way is int) or not (item.get("up") is float) or not is_finite(item.up) or item.up < 0.0 or item.up > 400.0):
		for key: String in ["way", "up", "lean"]:
			item.erase(key)
	if item.has("lean") and not (item.has("way") and item.lean is Array and item.lean.size() == 3 and item.lean.all(func(v: Variant) -> bool: return v is float and absf(v) <= 1.0) and item.lean[1] > 0.5):
		item.erase("lean")
	if not item.has("way") and (item.has("on") and not (item.on is float or item.on is int) or item.has("on") != item.has("up") or item.has("up") and not (item.up is float and item.up >= 0.0 and item.up < 9.0)):
		item.erase("on")
		item.erase("up")
	if item.has("life") and not Life.is_sound(item.life):
		item.erase("life")
	if item.has("big") and not (item.type == "drawing" and (item.big is float or item.big is int)):
		item.erase("big")
	if item.has("let_be") and not item.let_be is float:
		item.erase("let_be")
	if item.has("needs") and not Life.needs_are_sound(item.needs):
		item.erase("needs")
	if item.has("tune") and not Tune.is_sound(item.tune):
		item.erase("tune")
	if item.has("cells") and not Automaton.is_sound(item.cells):
		item.erase("cells")
	if item.has("moves") and not Moves.is_sound(item.moves):
		item.erase("moves")
	if item.has("becomes") and not Becoming.is_going(item.becomes):
		item.erase("becomes")
	if item.has("bond") and not Bond.is_sound(item.bond):
		item.erase("bond")
	if item.has("sky") and not FarSky.is_sound(item.sky):
		item.erase("sky")
	if item.has("flip") and not Flipbook.is_sound(item.flip):
		item.erase("flip")
	if item.has("shape_by") and not item.shape_by is String:
		item.erase("shape_by")
	if item.has("voice") and not item.voice is String:
		item.erase("voice")
	if item.has("making") and not Pastime.making_is_sound(item.making):
		item.erase("making")
	if item.has("picture") and YourHands.picture_from(item.picture) == null:
		item.erase("picture")
	if item.has("hand") and not Hand.is_sound(item.hand):
		item.erase("hand")
	if item.has("chart") and not Chart.is_sound(item.chart):
		item.erase("chart")
	if item.has("feast") and not Air.is_sound(item.feast):
		item.erase("feast")
	if item.has("air") and not Air.is_sound(item.air):
		item.erase("air")
	if item.has("stuff") and not Stuff.is_sound(item.stuff):
		item.erase("stuff")
	if item.has("luck") and not Luck.is_sound(item.luck):
		item.erase("luck")
	if item.has("law") and not LawField.is_sound(item.law):
		item.erase("law")
	if item.has("seen") and not (item.seen is Dictionary and item.seen.values().all(func(s: Variant) -> bool: return s is Dictionary and s.get("says") is String and s.get("guess") is String)):
		item.erase("seen")
	match item.get("type"):
		"plan": return PlanSheet.is_sound(item)
		"piece", "drawing":
			if not item.get("recipe") is Dictionary or not item.get("colors") is Array or item.colors.size() < 6 or not item.has("seed"):
				return false
			if not item.has("podium" if item.type == "piece" else "paper"):
				return false
			if item.type == "piece" and item.recipe.has("flat"):
				return false
			# One with a known size was built before; anything wrong with it shows when it's needed.
			return item.has("size") or design_of(item.recipe).problem == ""
		"furniture":
			return Furniture.PARTS.has(item.get("kind")) and item.has("color")
	return false
