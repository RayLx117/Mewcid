class_name Desktop
extends Control
## What the screens show when somebody sits down: a small, plain desktop with a few apps and room for more.
##   Browser   the real web, see web.gd
##   Roller    a big number, and whatever the internet has under it, see roller.gd
##   Printer   only for you: anything from a page, a file or a word becomes a sheet of paper, see print_shop.gd
##   Builds    only for you: a picture of everything that was built here. Change it or take it away, see build_manager.gd
##   Cat, Raccoon   only for you: what each of them wrote, is into, means to do and made. Read it, change it, cross it out, add to it.
## The animals use it with the same pointer as you. The apps about themselves don't open for them.

signal landed(one: Dictionary)

const APPS := ["browser", "roller", "printer", "builds", "cat", "raccoon"]
const ONLY_YOURS := ["printer", "builds", "cat", "raccoon"]
const NAMES := {"browser": "Browser", "roller": "Roller", "printer": "Printer", "builds": "Builds", "cat": "Cat", "raccoon": "Raccoon"}
const INK := Color("e9f1ff")
const SOFT := Color("9fb0d8")
const GOLD := Color("ffd36b")
const TABS := {"cat": ["Journal", "Mind", "Interests", "Channels", "Curious", "Plans", "Made", "About you"], "raccoon": ["Journal", "Mind", "Interests", "Channels", "Curious", "Plans", "Buildings", "Made", "About you"]}
const SPIN := 2.4              # the least it rolls
const DIGITS := 9
const MOST_ROWS := 60
## Small pictures, a letter for each color.
const PAINTS := {"p": "ff8fc4", "y": "ffd36b", "g": "7fe3c4", "b": "8fb4ff", "w": "f4f0ff", "k": "1b2240", "v": "b79cff", "o": "ffab7a", "d": "5b6796", "s": "aeb9de"}
const PICTURES := {
	"browser": ["....gggg....", "..ggbbbgbb..", ".gggbbggbbb.", ".ggbbbgggbb.", "bbgbbbbggbbb", "bbbbbbbbgbbb", "bbbbggbbbbbb", "bbbggggbbbgb", ".bbbgggbbgg.", ".bbbggbbbgg.", "..bbgbbbgg..", "....bbbb...."],
	"roller": ["............", ".pppppppppp.", ".pkkppppkkp.", ".pkkppppkkp.", ".vppppppppv.", ".vvvvkkvvvv.", ".bvvvkkvvvb.", ".bbbbbbbbbb.", ".bkkbbbbkkb.", ".gkkbbbbkkg.", ".gggggggggg.", "............"],
	"printer": ["...wwwwww...", "...wbbbbw...", "...wbggbw...", ".vvvvvvvvvv.", "vvvvvvvvvvvv", "vkkkkkkkkypv", "vvvvvvvvvvvv", "ddwwwwwwwwdd", ".dwbbbbbbwd.", "..wbbwwbbw..", "..wbwbbwbw..", "..wwwwwwww.."],
	"builds": [".....yy.....", "....yyyy....", "...yyyyyy...", "..yyyyyyyy..", ".yyyyyyyyyy.", "..pppppppp..", "..pwwppwwp..", "..pwwppwwp..", "gg.pppppp.vv", "gggppkkppvvv", "gggppkkppvvv", "gggppkkppvvv"],
	"cat": [".p........y.", ".pp......yy.", ".pppggggyyy.", ".ppgggggyyb.", ".pgggggggbb.", ".gkkgggbkkb.", ".gkwggbbkwb.", ".ggggppbbbb.", ".vggggbbbbv.", ".vvgggbbbvv.", "..vvvbbbvv..", "............"],
	"raccoon": [".g........o.", ".gg......oo.", ".gggssssooo.", "..ssssssss..", ".skkkssdkkd.", "skkwkssdkwkd", "skkkkssdkkkd", ".sskswwskss.", "..swwkkwws..", "...swwwws...", "....ssss....", "............"],
}


class Picture extends Control:
	var rows: Array
	var dot := 8.0

	func _init(of: Array, big := 8.0) -> void:
		rows = of
		dot = big
		custom_minimum_size = Vector2(12, 12) * dot
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_delta: float) -> void:
		if is_visible_in_tree() and Engine.get_process_frames() % 6 == 0:
			queue_redraw()

	func _draw() -> void:
		var now := Time.get_ticks_msec() * 0.00012
		for y in rows.size():
			for x in rows[y].length():
				var letter: String = rows[y][x]
				if letter == ".":
					continue
				var c := Color(PAINTS[letter])
				if letter != "k" and letter != "w": # slowly, like everything here
					c = c.lerp(Color.from_hsv(fposmod(c.h + 0.09, 1.0), c.s, c.v), 0.5 + 0.5 * sin(now * TAU + (x * 0.5 + y * 0.8)))
				draw_rect(Rect2(x * dot, y * dot, dot, dot), c)


var app := ""                  # "" is the desktop itself
var result := {}               # what the roller shows
var rolling := false
var web: Web
var shop: PrintShop             # while its window is open
var builds: BuildManager        # and that one

var _world: World
var _home := Control.new()
var _clock: Label
var _icons := {}               # app -> Button
var _window: Control
var _spots := {}               # name -> Control, for whoever points at it
var _tab := ""
var _rows: VBoxContainer
var _digits: Array[Label] = []
var _spun := 0.0
var _came := false
var _next_digit := 0.0
var _said: Label
var _what: Label
var _after: Control
var _tick := 0.0


func _init(of: Web) -> void:
	web = of
	_world = web.beside._world if web.beside else null
	size = Vector2(Web.VIEW)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	var back := SoftUi.Block.new(size + Vector2(56, 56), ["5a78cc", "8a6cd4", "4496bc"], 28.0)
	back.position = Vector2(-28, -28)
	back.there = 1.0
	back.vivid = 0.9
	add_child(back)
	add_child(_home)
	_home.size = size
	_home.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clock = SoftUi.label(_home, 20, 0.7)
	_clock.position = Vector2(size.x - 330, 18)
	_clock.size = Vector2(310, 24)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for i in APPS.size():
		var name: String = APPS[i]
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(size.x * 0.5 - APPS.size() * 90.0 + i * 180.0 + 5.0, 236)
		b.size = Vector2(170, 170)
		b.pressed.connect(open_app.bind(name))
		_home.add_child(b)
		var picture := Picture.new(PICTURES[name], 9.0)
		picture.position = Vector2(31, 12)
		b.add_child(picture)
		var called := SoftUi.label(b, 20)
		called.text = NAMES[name]
		called.position = Vector2(0, 134)
		called.size = Vector2(170, 24)
		_icons[name] = b
	go_home()


## Anything in here somebody can point at: an app, "home", "roll", "look up". In the view's own places.
func spot_of(what: String) -> Vector2:
	var c: Control = _icons.get(what) if app == "" else _spots.get(what)
	return c.get_global_rect().get_center() if c and is_instance_valid(c) and c.is_visible_in_tree() else Vector2(-1, -1)


func is_yours() -> bool:
	return web.in_use == "you"


func go_home() -> void:
	app = ""
	visible = true
	_close()
	_home.visible = true
	for name: String in ONLY_YOURS:
		_icons[name].modulate.a = 1.0 if is_yours() else 0.35
		_icons[name].disabled = not is_yours()
	if _world and _world.friend == null:
		_icons.raccoon.visible = false
	_tell_time()


func open_app(name: String) -> void:
	if not APPS.has(name) or (name in ONLY_YOURS and not is_yours()):
		return
	_close()
	app = name
	_home.visible = false
	match name:
		"browser":
			visible = false
			web.show_page()
		"roller": _build_roller()
		"printer":
			_open_window("Printer")
			shop = PrintShop.new(self, _world)
			_window.add_child(shop)
		"builds":
			_open_window("Builds")
			builds = BuildManager.new(self, _world)
			_window.add_child(builds)
		_: _build_book()


func _close() -> void:
	if is_instance_valid(_window):
		_window.visible = false
		_window.queue_free()
	_window = null
	shop = null
	builds = null
	_rows = null
	_spots = {}
	_digits = []
	rolling = false


func _open_window(title: String) -> void:
	_window = Control.new()
	_window.size = size
	_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_window)
	var top := ColorRect.new()
	top.color = Color("18223c")
	top.size = Vector2(size.x, 52)
	_window.add_child(top)
	var small := Picture.new(PICTURES[app], 3.0)
	small.position = Vector2(12, 8)
	_window.add_child(small)
	var name := SoftUi.label(_window, 20)
	name.text = title
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name.position = Vector2(60, 14)
	_spots.home = _button(_window, "back to the desktop", Rect2(size.x - 256, 8, 244, 36), go_home)


func _button(to: Node, text: String, at: Rect2, does: Callable, big := 20) -> Button:
	return button_on(to, text, at, does, big)


static func button_on(to: Node, text: String, at: Rect2, does: Callable, big := 20) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.position = at.position
	b.size = at.size
	b.custom_minimum_size = at.size
	b.clip_text = true
	b.add_theme_font_size_override("font_size", big)
	b.pressed.connect(does)
	to.add_child(b)
	return b


func _tell_time() -> void:
	var now := Time.get_time_dict_from_system()
	_clock.text = "%d:%02d" % [now.hour, now.minute]


func pass_time(delta: float) -> void:
	if not visible:
		return
	_tick += delta
	if _tick > 1.0:
		_tick = 0.0
		_tell_time()
	if rolling:
		_spun += delta
		_next_digit -= delta
		if _next_digit <= 0.0:
			_next_digit = 0.05
			var said := str(result.get("number", "")) if _came else ""
			said = " ".repeat(maxi(DIGITS - said.length(), 0)) + said.right(DIGITS)
			# From the left, one after the other, they stop.
			var still := clampi(int((_spun - SPIN) / 0.16), 0, DIGITS) if _came else 0
			for i in DIGITS:
				_digits[i].text = (said[i] if said[i] != " " else "") if i < still else str(randi() % 10)
			if still >= DIGITS:
				_land()


## The printer's window, whatever you were doing.
func to_print() -> PrintShop:
	if _world == null or not is_yours():
		return null
	visible = true
	if shop == null:
		open_app("printer")
	return shop


# --- The roller -----------------------------------------------------------------------------

func _build_roller() -> void:
	_open_window("Roller")
	for i in DIGITS:
		var bed := SoftUi.Block.new(Vector2(80, 104), [["b48cf0", "d088c8", "90a0f4"], ["78bcd8", "90a0f4", "78ccb8"]][i % 2], 8.0)
		bed.position = Vector2(size.x * 0.5 - DIGITS * 44.0 + i * 88.0 + 4.0, 92)
		bed.vivid = 1.0
		_window.add_child(bed)
		var d := SoftUi.label(bed, 70)
		d.size = Vector2(80, 104)
		d.position = Vector2(4, 8)
		d.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		d.text = ""
		_digits.append(d)
	_said = SoftUi.label(_window, 40)
	_said.position = Vector2(40, 226)
	_said.size = Vector2(size.x - 80, 90)
	_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_said.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_what = SoftUi.label(_window, 20, 0.7)
	_what.position = Vector2(80, 322)
	_what.size = Vector2(size.x - 160, 50)
	_what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_spots.roll = _button(_window, "roll", Rect2(size.x * 0.5 - 130, 388, 260, 62), roll, 40)
	_after = HBoxContainer.new()
	_after.position = Vector2(0, 470)
	_after.size = Vector2(size.x, 44)
	_after.alignment = BoxContainer.ALIGNMENT_CENTER
	_after.add_theme_constant_override("separation", 14)
	_window.add_child(_after)
	_show_result()
	var old := VBoxContainer.new()
	old.position = Vector2(80, 534)
	old.size = Vector2(size.x - 160, 120)
	_window.add_child(old)
	if _world:
		for one in _world.roller.last.slice(0, 4):
			var l := SoftUi.label(old, 20, 0.45)
			l.text = "%s   %s%s" % [one.number, one.name.left(48), "" if one.by == "you" else "   (the %s)" % one.by]
			l.clip_text = true


func roll() -> void:
	if rolling or _world == null:
		return
	if app != "roller":
		open_app("roller")
	result = {}
	rolling = true
	_came = false
	_spun = 0.0
	_show_result()
	var window := _window
	_world.roller.roll(web.in_use, func(one: Dictionary) -> void:
		if is_instance_valid(window) and window == _window:
			result = one
			_came = true)


func _land() -> void:
	rolling = false
	_show_result()
	landed.emit(result)


func _show_result() -> void:
	for old in _after.get_children():
		old.queue_free()
	_said.text = str(result.get("name", ""))
	_what.text = str(result.get("is", ""))
	if rolling:
		_what.text = "..."
	elif result.is_empty():
		_what.text = "a number, and whatever the internet has there" if not _came else "nobody answered. try again."
	if result.is_empty() or rolling:
		return
	for i in DIGITS:
		_digits[i].text = str(result.number).right(DIGITS).lpad(DIGITS)[i].strip_edges()
	_spots["look up"] = _button(_after, "look it up", Rect2(0, 0, 210, 42), look_it_up)
	if is_yours() and _world:
		for m in _world.minds():
			_button(_after, "give it to the " + m.whose, Rect2(0, 0, 300, 42), func() -> void: give_to(m))


func look_it_up() -> void:
	var one := result
	if one.is_empty():
		return
	open_app("browser")
	web.open(Web.ask_address(words_for(one), web.in_use))


## What to type to find that and nothing else with the same name.
static func words_for(one: Dictionary) -> String:
	return one.name.replace(",", " ").replace("  ", " ")


## You put something into its head.
func give_to(m: CatMind) -> void:
	if result.is_empty():
		return
	m.feelings.takes_up(result.name, 0.9, result)
	m.agenda.add("look up", words_for(result), "you")
	m.feelings.feel("you gave it something to wonder about", {"interest": 0.2, "you.warmth": 0.01}, "\"%s\". It was there when I sat down. I think it's for me." % result.name)
	_what.text = "the %s has it now" % m.whose


# --- The two books ----------------------------------------------------------------------------

func _mind() -> CatMind:
	return _world.friend if app == "raccoon" else _world.mind


func _build_book() -> void:
	if _world == null or _mind() == null:
		go_home()
		return
	_open_window("The %s" % app)
	var tabs := VBoxContainer.new()
	tabs.position = Vector2(20, 76)
	tabs.add_theme_constant_override("separation", 10)
	_window.add_child(tabs)
	if not TABS[app].has(_tab):
		_tab = TABS[app][0]
	for t: String in TABS[app]:
		var b := _button(tabs, t, Rect2(0, 0, 190, 44), func() -> void:
			_tab = t
			_write())
		_spots[t] = b
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(232, 76)
	scroll.size = Vector2(size.x - 252, size.y - 96)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_window.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 6)
	scroll.add_child(_rows)
	_write()


func _write() -> void:
	if _rows == null:
		return
	for old in _rows.get_children():
		_rows.remove_child(old)
		old.queue_free()
	for t: String in TABS[app]:
		_spots[t].add_theme_color_override("font_color", GOLD if t == _tab else SOFT)
	var adds := adding(_mind(), _tab)
	if not adds.is_empty():
		_line("", adds[0], func(text: String) -> void:
			if text.strip_edges() != "":
				adds[1].call(text.strip_edges())
			_write.call_deferred())
	if _tab == "Mind":
		_rows.add_child(MindView.new(_mind(), Vector2(size.x - 280, 400)))
		_note("where it is good to be, for %s" % ("the cat" if _mind().whose == "cat" else "the raccoon"))
		_rows.add_child(MindView.Heart.new(_mind(), Vector2(size.x - 280, 150)))
	var all := rows_of(_mind(), _tab)
	if all.is_empty():
		_note("nothing here yet")
	for row: Dictionary in all.slice(0, MOST_ROWS):
		_row(row)


func _note(text: String) -> void:
	var l := SoftUi.label(_rows, 20, 0.5)
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


func _line(text: String, hint: String, done: Callable, to: Node = null) -> LineEdit:
	var e := LineEdit.new()
	e.text = text
	e.placeholder_text = hint
	e.max_length = 400
	e.context_menu_enabled = false
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.add_theme_font_size_override("font_size", 20)
	e.text_submitted.connect(func(now: String) -> void:
		e.release_focus()
		done.call(now))
	(to if to else _rows).add_child(e)
	return e


## {"text", "head", "more", "set": func(text), "up", "down", "drop"}, only what can be done with it.
func _row(row: Dictionary) -> void:
	if row.get("head", "") != "":
		_note(row.head)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	_rows.add_child(line)
	if row.has("set"):
		var e := _line(row.text, "", func(text: String) -> void:
			row.set.call(text.strip_edges())
			_write.call_deferred(), line)
		e.tooltip_text = row.text
	else:
		var l := SoftUi.label(line, 20, 0.9)
		l.text = row.text
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if row.get("more", "") != "":
		var m := SoftUi.label(line, 20, 0.5)
		m.text = row.more
	for b: Array in [["down", "-"], ["up", "+"], ["drop", "x"]]:
		if row.has(b[0]):
			_button(line, b[1], Rect2(0, 0, 40, 36), func() -> void:
				row[b[0]].call()
				_write.call_deferred())


## What can be added on a page: [the hint, what happens with the words].
static func adding(m: CatMind, tab: String) -> Array:
	var f := m.feelings
	match tab:
		"Journal": return ["write something into it", func(text: String) -> void:
			f.notes.append({"age": f.age, "text": text, "mood": f.mood()})]
		"Interests": return ["something it should be into", func(text: String) -> void:
			f.takes_up(text, 0.95)
			m.agenda.add("look up", text, "you")]
		"Channels": return ["a YouTube channel it should watch", func(text: String) -> void:
			var c := m.online.channels.add(text, "you")
			if not c.is_empty():
				m.agenda.add("look up", "videos by " + c.name, "you")]
		"Curious": return ["something people do, like flying a kite", func(text: String) -> void: m.curious.you_plant(text)]
		"Plans": return ["draw a whale, look up volcanoes, build a library...", func(text: String) -> void:
			var what := Agenda.read(text)
			m.agenda.add(what[0], what[1], "you", text)]
		"Buildings": return ["a library for owls...", func(text: String) -> void:
			var what := Agenda.read(text if text.begins_with("build") else "build " + text)
			m.agenda.add("build", what[1], "you", text)]
	return []


static func rows_of(m: CatMind, tab: String) -> Array:
	var f := m.feelings
	var world := m._world
	var out := []
	match tab:
		"Journal":
			for i in range(f.notes.size() - 1, maxi(f.notes.size() - MOST_ROWS, 0) - 1, -1):
				var n: Dictionary = f.notes[i]
				out.append({"text": n.text, "set": func(to: String) -> void: n.text = to, "drop": func() -> void: f.notes.erase(n)})
		"Interests":
			var names: Array = f.subjects.keys()
			names.sort_custom(func(a: String, b: String) -> bool: return f.subjects[a].interest > f.subjects[b].interest)
			for name: String in names:
				var s: Dictionary = f.subjects[name]
				var how := "had enough of it" if f.is_resting(name) else ("can't stop" if name == f.into or name == f.obsession else ("loves it" if s.interest > 0.7 else ("likes it" if s.interest > 0.4 else "a little")))
				out.append({"text": name, "more": how, "set": func(to: String) -> void: f.turns_out(name, to),
					"up": func() -> void: f.takes_up(name, minf(s.interest + 0.25, 1.0)),
					"down": func() -> void:
						s.interest = maxf(s.interest - 0.25, 0.0)
						s.base = minf(s.base, s.interest),
					"drop": func() -> void: m.forgets(name)})
		"Mind":
			for row: Array in m.nerves.told() + m.online.told():
				out.append({"head": row[0], "text": row[1]})
		"Channels": # whose films it watches
			for c: Dictionary in m.online.channels.list:
				var how := "couldn't find it" if c.missing > 1 else ("wants to look for it" if c.last <= 0.0 else ("loves it" if c.liking > 0.7 else ("likes it" if c.liking > 0.4 else "not so much")))
				out.append({"head": "from you" if c.by == "you" else "found it by itself", "text": c.name, "more": how + (", %d seen" % c.seen if c.seen > 0 else ""),
					"up": func() -> void: c.merge({"liking": minf(c.liking + 0.2, 1.0), "missing": 0}, true),
					"down": func() -> void: c.liking = maxf(c.liking - 0.2, 0.05),
					"drop": func() -> void: m.online.channels.drop(c)})
		"Curious": # what it understood that people do, and how far it got with it
			var all: Array = m.curious.cards.values().filter(func(c: Dictionary) -> bool: return c.state != "gone")
			all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Curious._worth(a) > Curious._worth(b))
			for c: Dictionary in all:
				var says: String = c.tell if c.tell != "" else (c.told[0] if not c.told.is_empty() else "")
				out.append({"head": c.doing, "text": says + ("" if c.how.is_empty() else "  (" + ", then ".join(PackedStringArray(c.how.slice(0, 3))) + ")"),
					"more": {"heard": "read about it", "wonders": "how does it go?", "knows": "wants to try it" if c.pull >= Curious.WANTS_AT else "knows how it goes", "asked": "asked the creator", "did": "did it"}[c.state],
					"up": func() -> void: c.pull = minf(c.pull + 0.2, 1.0), "down": func() -> void: c.pull = maxf(c.pull - 0.2, 0.0), "drop": func() -> void: m.curious.cards.erase(c.doing)})
		"Plans":
			out.append({"text": "right now: " + Doings.told(m)})
			if m.architect.is_first_job(): # that can't be crossed out
				out.append({"text": "first of all: the middle and the four main roads", "more": "comes before everything else"})
			for p: Dictionary in m.agenda.list:
				out.append({"text": Agenda.told(p), "more": "from you" if p.by == "you" else "", "set": func(to: String) -> void:
						var what := Agenda.read(to)
						p.do = what[0]
						p.about = Gate.cut(Gate.plain(what[1]), 60)
						p.words = to, "drop": func() -> void: m.agenda.list.erase(p)})
			for r: Dictionary in world.buildings.requests if m.whose == "raccoon" else world.buildings.requests.filter(func(r: Dictionary) -> bool: return r.by == "cat"):
				out.append(_wished(r, world))
			for a: Dictionary in world.creator.asks:
				if a.by.contains(m.whose) and not a.state in ["made", "no"]:
					out.append({"text": "be able to do this: " + a.doing, "more": "asked the creator", "drop": func() -> void: world.creator.decline(a)})
			for key: String in m._days.hobbies():
				out.append({"text": "every day: " + Days.name_of(key), "more": "%d days in a row" % m._days.streak(key), "drop": func() -> void: m._days.things[key].is = false})
			for w: Dictionary in f.wonders:
				out.append({"text": w.q, "more": "wonders", "set": func(to: String) -> void: w.q = to, "drop": func() -> void: f.wonders.erase(w)})
			if not m.craze.now.is_empty():
				for l: Array in m.craze.now.next.slice(0, 5):
					out.append({"text": "read \"%s\"" % l[1], "more": m.craze.of(), "drop": func() -> void: m.craze.now.next.erase(l)})
		"Buildings":
			for r: Dictionary in world.buildings.requests:
				out.append(_wished(r, world))
			for i in range(world.buildings.list.size() - 1, -1, -1):
				var b: Dictionary = world.buildings.list[i]
				out.append({"head": b.name, "text": b.words if b.get("words", "") != "" else "for %s" % b.get("for", "nothing yet"), "more": "" if b.phase == "done" else str(b.phase),
					"set": func(to: String) -> void: b.words = Gate.cut(Gate.plain(to), 160)})
		"Made":
			for i in range(world.items.size() - 1, -1, -1):
				var item: Dictionary = world.items[i]
				if World.maker_of(item) == m.whose and item.has("recipe") and out.size() < MOST_ROWS:
					out.append({"head": World.name_of(item), "text": item.get("why", ""), "set": func(to: String) -> void: item.why = to, "drop": func() -> void: item.why = ""})
		"About you":
			var keys := []
			var lines := m._with_you.told(keys)
			for i in lines.size():
				out.append({"text": lines[i], "drop": func() -> void: m._with_you.forget_belief(keys[i])})
	return out


static func _wished(r: Dictionary, world: World) -> Dictionary:
	return {"text": "build %s" % r.for, "more": "for " + ("you" if r.by == "you" else ("the cat" if r.by == "cat" else "himself")), "set": func(to: String) -> void:
			r.for = Gate.cut(Agenda.read(to)[1], 40), "drop": func() -> void: world.buildings.requests.erase(r)}
