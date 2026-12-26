class_name BuildManager
extends Control
## The app where you see everything that was built here, with a picture of each: what the raccoon built, what the cat made and what is
## yours, in folders. Anything can be taken away, one or a whole folder, and of anything you can say how it should be different.
## The starting area and its four roads are one thing: take them away and he wants to build them again, and asks you how.

const PICTURE := Vector2i(256, 150)
const ACROSS := 3
const PAGE := 24                 # cards at a time
const SURE := 3.5                # seconds to press "delete" once more
const EDGE := {"house": "Buildings", "measured": "Buildings", "garden": "Gardens", "mega": "Mega structures", "raised": "Ways up in the air", "arcade": "Arches"}

static var _pictures := {}       # what was photographed already

var who := "raccoon"
var folder := ""
var said: Label

var _desk: Desktop
var _world: World
var _tabs := {}
var _folders: VBoxContainer
var _grid: GridContainer
var _under: HBoxContainer
var _page := 0
var _cards := []                 # the ones on this page
var _waits := []                 # [card, TextureRect] without a picture yet
var _sure := {}                  # {"key", "until"}
var _shot: CubeShot
var _busy := false
var _count := -1
var _look := 0.0


func _init(desk: Desktop, world: World) -> void:
	_desk = desk
	_world = world
	size = desk.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var x := 20.0
	for t: String in ["raccoon", "cat", "you"]:
		_tabs[t] = desk._button(self, {"raccoon": "Raccoon", "cat": "Cat", "you": "Yours"}[t], Rect2(x, 62, 150, 40), func() -> void: show_tab(t))
		x += 160.0
	said = SoftUi.label(self, 20, 0.75)
	said.position = Vector2(x + 10, 70)
	said.clip_text = true
	said.size = Vector2(size.x - x - 30, 26)
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_folders = _scrolls(Rect2(20, 116, 236, size.y - 132), VBoxContainer.new())
	_folders.add_theme_constant_override("separation", 6)
	var right := _scrolls(Rect2(272, 116, size.x - 288, size.y - 132), VBoxContainer.new())
	right.add_theme_constant_override("separation", 10)
	_grid = GridContainer.new()
	_grid.columns = ACROSS
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	right.add_child(_grid)
	_under = HBoxContainer.new()
	_under.add_theme_constant_override("separation", 10)
	right.add_child(_under)
	if world.friend == null:
		who = "cat"
	show_tab(who)


func _scrolls(at: Rect2, inside: Control) -> Control:
	var s := ScrollContainer.new()
	s.position = at.position
	s.size = at.size
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(inside)
	add_child(s)
	return inside


func show_tab(t: String) -> void:
	who = t
	folder = ""
	_page = 0
	fill()


func open_folder(name: String) -> void:
	folder = name
	_page = 0
	fill()


## Everything new, from what is there now.
func fill() -> void:
	for t: String in _tabs:
		_tabs[t].add_theme_color_override("font_color", Desktop.GOLD if t == who else Desktop.SOFT)
	var all := folders_of(_world, who)
	_count = _how_many()
	if not all.has(folder):
		folder = all.keys()[0] if not all.is_empty() else ""
	_empty(_folders)
	for name: String in all:
		var b := _desk._button(_folders, "%s  %d" % [name, all[name].size()] if all[name].size() > 1 else name, Rect2(0, 0, 226, 40), open_folder.bind(name))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_color_override("font_color", Desktop.GOLD if name == folder else Desktop.SOFT)
	_empty(_grid)
	_empty(_under)
	_waits.clear()
	_sure = {}
	var here: Array = all.get(folder, [])
	_page = clampi(_page, 0, maxi((here.size() - 1) / PAGE, 0))
	_cards = here.slice(_page * PAGE, (_page + 1) * PAGE)
	for card: Dictionary in _cards:
		_put(card)
	if here.is_empty():
		var l := SoftUi.label(_grid, 20, 0.5)
		l.text = {"raccoon": "he hasn't built anything yet", "cat": "it hasn't made anything yet", "you": "nothing of yours yet. the printer helps."}[who]
	if here.size() > PAGE:
		_desk._button(_under, "back", Rect2(0, 0, 120, 40), func() -> void: _turn(-1))
		_desk._button(_under, "more", Rect2(0, 0, 120, 40), func() -> void: _turn(1))
	if here.size() > 1:
		var b := _desk._button(_under, "delete all %d" % here.size(), Rect2(0, 0, 260, 40), func() -> void: pass)
		b.pressed.connect(func() -> void: _twice("all", b, func() -> void:
			for card: Dictionary in here:
				remove(card)
			_tell("all of \"%s\" is gone" % folder)
			fill.call_deferred()))


func _turn(by: int) -> void:
	_page = maxi(_page + by, 0)
	fill()


static func _empty(box: Node) -> void:
	for old in box.get_children():
		box.remove_child(old)
		old.queue_free()


func _put(card: Dictionary) -> void:
	var bed := ColorRect.new()
	bed.color = Color("18223c")
	bed.custom_minimum_size = Vector2(PICTURE.x + 12, PICTURE.y + 104)
	_grid.add_child(bed)
	var shot := TextureRect.new()
	shot.position = Vector2(6, 6)
	shot.size = Vector2(PICTURE)
	shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bed.add_child(shot)
	_waits.append([card, shot])
	var name := SoftUi.label(bed, 20)
	name.text = card.name
	name.position = Vector2(8, PICTURE.y + 8)
	name.clip_text = true
	name.size = Vector2(PICTURE.x - 4, 24)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var how := SoftUi.label(bed, 16, 0.55)
	how.text = card.state
	how.position = Vector2(8, PICTURE.y + 34)
	how.clip_text = true
	how.size = Vector2(PICTURE.x - 4, 22)
	how.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var low := PICTURE.y + 62.0
	var gone: Button = _desk._button(bed, "delete", Rect2(PICTURE.x * 0.5 + 10, low, PICTURE.x * 0.5 - 4, 34), func() -> void: pass)
	gone.pressed.connect(func() -> void: _twice(card.key, gone, func() -> void:
		_tell(remove(card))
		fill.call_deferred()))
	card.delete = gone
	if card.can_change:
		var other: Button = _desk._button(bed, "change", Rect2(6, low, PICTURE.x * 0.5 - 4, 34), func() -> void: pass)
		other.pressed.connect(func() -> void: _ask(card, bed, other, gone, low))
		card.change = other


## Where the two buttons were, you write what should be different.
func _ask(card: Dictionary, bed: Control, other: Button, gone: Button, low: float) -> void:
	other.visible = false
	gone.visible = false
	var e := LineEdit.new()
	e.placeholder_text = card.hint
	e.max_length = 300
	e.context_menu_enabled = false
	e.position = Vector2(6, low)
	e.size = Vector2(PICTURE.x, 34)
	e.add_theme_font_size_override("font_size", 18)
	bed.add_child(e)
	card.line = e
	e.grab_focus.call_deferred()
	e.text_submitted.connect(func(now: String) -> void:
		if now.strip_edges() != "":
			_tell(change(card, now.strip_edges()))
		fill.call_deferred())


## Nothing goes at the first click.
func _twice(key: String, b: Button, does: Callable) -> void:
	if _sure.get("key", "") == key and Time.get_ticks_msec() < _sure.until:
		_sure = {}
		does.call()
		return
	if _sure.has("b") and is_instance_valid(_sure.b):
		_sure.b.text = _sure.was
	_sure = {"key": key, "until": Time.get_ticks_msec() + int(SURE * 1000.0), "b": b, "was": b.text}
	b.text = "sure?"


func _tell(words: String) -> void:
	said.text = words


func _process(delta: float) -> void:
	if not _sure.is_empty() and Time.get_ticks_msec() > _sure.until:
		if is_instance_valid(_sure.b):
			_sure.b.text = _sure.was
		_sure = {}
	if not _busy and not _waits.is_empty():
		_photograph(_waits.pop_front())
	_look += delta
	if _look > 2.0:
		_look = 0.0
		if _how_many() != _count and _sure.is_empty() and not _cards.any(func(c: Dictionary) -> bool: return is_instance_valid(c.get("line"))): # somebody built something in the meantime
			fill()


func _how_many() -> int:
	return _world.items.size() * 1000 + _world.buildings.list.size() * 7 + _world.buildings.done().size()


# --- What there is ------------------------------------------------------------------------------------

## {folder: [cards]}. A card: {"key", "kind": "start", "building" or "thing", "ref", "name", "state", "can_change", "hint"}
static func folders_of(world: World, whose: String) -> Dictionary:
	var out := {}
	if whose == "raccoon":
		var first := world.buildings.list.filter(is_start)
		if not first.is_empty():
			var going := first.any(func(b: Dictionary) -> bool: return b.phase != "done")
			var city: CityLook = world.friend.architect.city if world.friend else null
			out["Starting area"] = [{"key": "start", "kind": "start", "ref": first[0], "name": "Starting area", "can_change": true, "hint": "all new, like a candy forest",
				"state": "%s%s" % [city.about if city and city.about != "" else "the middle and %d roads" % (first.size() - 1), ", he's at it" if going else ""]}]
	for b in world.buildings.list:
		var plan := Buildings.plan_of(b)
		if plan.is_empty() or is_start(b) or (whose == "you") != (b.has("built_by") or b.has("yours")) or whose == "cat":
			continue
		var into: String = EDGE.get(plan.kind, "Buildings")
		if plan.kind == "street":
			into = "Paths to the doors"
		elif plan.has("work"):
			into = "Statues and fountains"
		elif plan.kind == "house" and b.get("building", "") != "" and not b.building in ["room", "house", "building", "home"]:
			into = Cards.plural(b.building).capitalize()
		if not out.has(into):
			out[into] = []
		var about: String = b.get("for", "")
		out[into].append({"key": "b%d" % int(b.id), "kind": "building", "ref": b, "name": str(b.name).capitalize(), "can_change": plan.kind in ["house", "garden", "mega"], "hint": "bigger, with a red roof",
			"state": "he's at it" if b.phase != "done" and not b.has("yours") else ("for %s" % about if about != "" else {"street": "a path", "raised": "a way up in the air", "arcade": "arches"}.get(plan.kind, "a " + str(plan.kind)))})
	var loose := []
	for i in range(world.items.size() - 1, -1, -1):
		var item: Dictionary = world.items[i]
		if World.maker_of(item) != whose or not item.has("recipe") or item.has("map") or item.has("law"):
			continue
		var name := World.name_of(item)
		var card := {"key": "i%d" % int(item.id), "kind": "thing", "ref": item, "name": name.capitalize(), "can_change": item.type in ["piece", "drawing"], "hint": "blue, or a bigger one",
			"state": "a painting" if item.type == "drawing" else ("not finished" if item.has("unfinished") else "a sculpture")}
		var p := world.order.part(int(item.get("part", -1)))
		if p.is_empty():
			loose.append(card)
			continue
		var into: String = str(p.name).capitalize()
		if not out.has(into):
			out[into] = []
		out[into].append(card)
	if not loose.is_empty():
		out["Here and there"] = loose
	return out


## The middle and the four long roads belong together.
static func is_start(b: Dictionary) -> bool:
	var plan := Buildings.plan_of(b)
	return plan.get("kind", "") == "street" and (plan.key == "lobby" or str(plan.key).begins_with("long"))


# --- Taking away ----------------------------------------------------------------------------------------

## Returns what there is to say about it.
func remove(card: Dictionary) -> String:
	match card.kind:
		"start":
			take_start(_world)
			return "gone. he wants it back, and asks you how it should look."
		"building":
			take_building(_world, card.ref)
			return "%s is gone" % card.name
		_:
			return ("%s is gone" if take_thing(_world, card.ref) else "somebody has %s in their paws right now") % card.name


static func take_start(world: World) -> void:
	for b in world.buildings.list.filter(is_start):
		_raze(world, b)
	if world.friend:
		var he := world.friend
		he.architect.city.forget_all()
		he.feelings.feel("you took the whole middle away", {"interest": 0.4, "calm": -0.1}, "The middle is gone. All of it, and the roads. Everything is empty again. Good. I have better ideas now.")


static func take_building(world: World, b: Dictionary) -> void:
	if not world.buildings.list.any(func(o: Dictionary) -> bool: return is_same(o, b)):
		return
	var name: String = b.name
	var part := int(b.get("part", -1))
	_raze(world, b)
	for r in world.buildings.requests.filter(func(q: Dictionary) -> bool: return int(q.get("change", -1)) == int(b.id)):
		world.buildings.requests.erase(r)
	var p := world.order.part(part)
	if not p.is_empty():
		for way in world.buildings.list.filter(func(o: Dictionary) -> bool: return Buildings.plan_of(o).get("key", "") == "door %d" % part): # a path to nowhere
			_raze(world, way)
		p.no_house = world.feelings_of("raccoon").age # and he doesn't put the same one there again right away
		if world.order.members(p).is_empty() and p.kind == "things":
			world.order._drop(p)
	if world.friend:
		world.friend.feelings.feel("you took one of his buildings away", {"interest": 0.2, "calm": -0.1}, "\"%s\" isn't there anymore. %s took it away. There's a lot of room now where it was. I'm looking at the room." % [name, Senses._first(world.friend.feelings.your_name())])


static func _raze(world: World, b: Dictionary) -> void:
	if world.friend:
		world.friend.architect.dropped(b)
	b.plan = {} # or what stood there before would stay
	world.buildings.give_up(b)


static func take_thing(world: World, item: Dictionary) -> bool:
	if not is_same(world.by_id(int(item.id)), item) or world.is_in_use(item):
		return false
	var m := world.mind if World.maker_of(item) != "raccoon" else world.friend
	world.keep_in_mind(item)
	world.forget(item)
	if m and World.maker_of(item) == m.whose:
		m.feelings.feel("you took something away that it made", {"calm": -0.1}, "%s isn't there anymore. I made it, and then it was there, and now it's a place where it was." % Feelings.the(World.name_of(item)).capitalize())
	return true


# --- Making it different -----------------------------------------------------------------------------------

func change(card: Dictionary, words: String) -> String:
	match card.kind:
		"start":
			if _world.friend == null or not _world.friend.architect.city.wish(words):
				return "he's looking something up for it right now. try again in a minute."
			return "he heard it. first he looks it up, then the old one goes and the new one comes."
		"building": return change_building(_world, card.ref, words)
		_: return change_thing(_world, card.ref, words)


static func change_building(world: World, b: Dictionary, words: String) -> String:
	var he := world.friend
	if he == null:
		return "there's nobody here who builds"
	var plan := Buildings.plan_of(b)
	if b.phase != "done" and plan.kind != "mega":
		Meaning.clearer(world, words, "a building called \"%s\"" % b.name, func(clear: String) -> void: he.architect.redraw(b, clear))
		return "he draws it again"
	if plan.kind == "mega": # there's no changing those. It comes down, and a new one goes up
		var near := Blueprint.area_of(plan).get_center()
		var wish := {"for": b.get("for", ""), "by": "you", "at": he.feelings.age, "words": ("%s %s" % [b.get("words", ""), words]).strip_edges().right(200), "building": b.get("building", "") if b.get("building", "") != "" else "mega structure", "near": Architect.near_of([near, 0.0, Vector2.ZERO])}
		take_building(world, b)
		world.buildings.requests.push_front(wish)
		return "it comes down, and he builds a new one"
	Meaning.clearer(world, words, "a building called \"%s\"" % b.name, func(clear: String) -> void:
		world.buildings.requests.push_front({"for": b.name, "by": "you", "at": he.feelings.age, "words": clear, "building": b.get("building", ""), "change": int(b.id)}))
	return "he heard it and does it next"


static func change_thing(world: World, item: Dictionary, words: String) -> String:
	var m := world.friend if World.maker_of(item) == "raccoon" else world.mind
	var name := World.name_of(item)
	if m == null or world.is_in_use(item):
		return "somebody has it in their paws right now"
	var other: Array = m.deeds.instead(words, name)
	var sized := Exchange.SIZES.values().any(func(s: String) -> bool: return Deeds._hit(s, words.to_lower()) != null)
	if other[0] == "" and not sized and Agenda.family_in(words) != "":
		m.deeds._recolor(item, words)
		return "it has another color now"
	var about: String = other[0] if other[0] != "" else name
	var what := "draw" if item.type == "drawing" else "make"
	var spot := World.spot_of(item)
	take_thing(world, item)
	m.deeds._plan(m, what, about, words)
	m.deeds.places_ahead[about] = {"how": "there", "at": [spot.x, spot.y]}
	return "the old one is gone, and the %s makes a new one there" % m.whose


# --- Pictures -------------------------------------------------------------------------------------------------

func _photograph(row: Array) -> void:
	var card: Dictionary = row[0]
	var key := _key_of(card)
	if _pictures.has(key):
		_hang(row[1], _pictures[key])
		return
	if DisplayServer.get_name() == "headless":
		return
	_busy = true
	var shot: Texture2D = null
	if card.kind == "thing":
		var item: Dictionary = card.ref
		if item.type == "drawing":
			shot = ImageTexture.create_from_image(_world._ink_for(item, _world.design_of(item.recipe)))
		else:
			if _shot == null:
				_shot = CubeShot.new(PICTURE)
				add_child(_shot)
			var came := []
			var recipe: Dictionary = item.recipe.duplicate()
			_shot.take(recipe, func(t: Texture2D) -> void: came.append(t), World.colors_of(item))
			while came.is_empty():
				await get_tree().process_frame
			shot = came[0]
	else:
		var image: Image = await Portrait.of(_world, Buildings.plan_of(card.ref), PICTURE * 2)
		shot = ImageTexture.create_from_image(image) if image else null
	if _pictures.size() > 160:
		_pictures.clear()
	_pictures[key] = shot
	_busy = false
	_hang(row[1], shot)


static func _key_of(card: Dictionary) -> String:
	if card.kind == "thing":
		return "%d %s %d" % [int(card.ref.id), str(card.ref.get("colors", [])).md5_text(), card.ref.recipe.hash()]
	return "%s %d" % [card.key, Buildings.plan_of(card.ref).hash()]


func _hang(to: Variant, shot: Texture2D) -> void:
	if is_instance_valid(to) and shot:
		to.texture = shot
