class_name Journal
extends CanvasLayer
## What you can read: the cat's notebook, the story of a thing you stand in front of, and
## (F3) every feeling with its reasons, for checking that they make sense. Also your own turn at the
## computer, with your own mouse and keyboard.

const NEAR := 2.6

var _page: PanelContainer
var _title: Label
var _text: RichTextLabel
var _meters: Label
var _whys: Label
var _target := {}       # what E would read now
var _open := false
var _leaf := 0                # of the notebook: the cat's, what it thinks of you, then the same from the back
var _lines := []              # what the lines about you are about
var _shown := 0               # whose insides F3 shows: 0 nobody, 1 the cat, 2 the raccoon
var _side := 0          # of the computer, when you sit there
var _web: Web           # your own page, when you do

@onready var main: Node3D = get_parent()


func _ready() -> void:
	layer = 6 # not through the filter: this is for reading

	_page = PanelContainer.new()
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("d8cfba")
	paper.set_corner_radius_all(3)
	paper.set_content_margin_all(26)
	_page.add_theme_stylebox_override("panel", paper)
	_page.set_anchors_preset(Control.PRESET_CENTER)
	_page.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_page.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_page)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_page.add_child(box)
	_title = _label(20)
	_title.add_theme_color_override("font_color", Color("2a2440"))
	box.add_child(_title)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = false
	_text.custom_minimum_size = Vector2(500, 60)
	_text.fit_content = true
	_text.scroll_active = false
	_text.add_theme_color_override("default_color", Color("3a3450"))
	_text.add_theme_font_size_override("normal_font_size", 17)
	box.add_child(_text)
	_page.visible = false

	_meters = _label(11)
	_meters.position = Vector2(12, 12)
	var mono := SystemFont.new()
	mono.font_names = ["Consolas", "Menlo", "DejaVu Sans Mono", "monospace"]
	_meters.add_theme_font_override("font", mono)
	_meters.add_theme_color_override("font_outline_color", Color.BLACK)
	_meters.add_theme_constant_override("outline_size", 6)
	_meters.visible = false
	add_child(_meters)
	_whys = _meters.duplicate()
	add_child(_whys)


func _label(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	return l


func _process(_delta: float) -> void:
	_find_target()
	if _open and (_target.is_empty() or _target.has("computer")):
		close()
	if _meters.visible:
		var both := meters(main.world.friend if _shown == 2 and main.world.friend else main.mind).split("\non its mind")
		_meters.text = both[0]
		_whys.text = "on its mind" + both[1]
		_whys.position.x = 330


func _input(event: InputEvent) -> void:
	if main.player.seated and _web and _web.in_use == "you" and not main.panel.visible and not main.hands.is_busy() and not main.hands._field.visible:
		_at_the_keys(event)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and not main.player.seated:
		match event.physical_keycode:
			_ when main.chat.is_open(): return
			KEY_E: turn_the_page() if _open else main.e_box.press()
			KEY_R: # read about whatever you look at
				if _open:
					turn_the_page()
				elif not _target.has("computer") and main.carrying.held().is_empty():
					open()
			KEY_T: touch()
			KEY_0, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9: rub_out(event.physical_keycode - KEY_0)
			KEY_F3: # the cat, then the raccoon, then nothing
				_shown = (_shown + 1) % (3 if main.world.friend else 2)
				_meters.visible = _shown > 0
				_whys.visible = _shown > 0


# --- Your turn at the computer -------------------------------------------------------------

func sit_down(side: int, app := "") -> void:
	var player: Player = main.player
	if not Web.exists() or not main.world.web.on:
		main.carrying.tell("this copy has no browser in it" if not Web.exists() else "the internet is off, see the menu")
		return
	var there: CatMind = main.world.whoever_is_at(side)
	if there:
		there.you_want_a_turn()
		return
	_web = main.world.web.sit("you", side)
	if _web == null:
		return
	_side = side
	if app != "":
		_web.desk.open_app(app)
	player.seated = true
	player.lean_in(main.world.computer.close_up(side, player.VIEW), 0.6)
	player.body.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func stand_up() -> void:
	var player: Player = main.player
	if not player.seated:
		return
	player.seated = false
	if _web:
		_web.give_back("you")
	player.body.visible = true
	player.lean_back()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Everything goes to the page. Only Esc is yours: it lets go.
func _at_the_keys(event: InputEvent) -> void:
	var web := _web
	if event is InputEventKey:
		if event.keycode == KEY_ESCAPE:
			if event.pressed:
				stand_up()
		elif event.keycode == KEY_LEFT and event.alt_pressed:
			if event.pressed and not event.echo:
				web.back()
		else:
			web.pass_on(event)
			if event.pressed and not event.echo:
				main.world.sounds.key(main.player.position + Vector3(0, 1.0, -0.2), "enter" if event.keycode in [KEY_ENTER, KEY_KP_ENTER] else (" " if event.keycode == KEY_SPACE else "a"), 0.6)
	elif event is InputEventMouse:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_XBUTTON1:
			if event.pressed:
				web.back()
		else:
			var camera: Camera3D = main.player.camera
			var spot: Vector2 = main.world.computer.spot_on_screen(_side, camera.project_ray_origin(event.position), camera.project_ray_normal(event.position))
			web.pass_on(event, spot * Vector2(Web.VIEW))
	else:
		return
	get_viewport().set_input_as_handled()


func close() -> void:
	_open = false
	_leaf = 0
	_lines = []
	_page.visible = false


## The raccoon writes in the same notebook, from the back. After each one's notes comes what it thinks of you.
func turn_the_page() -> void:
	if not _target.has("notebook") or _leaf >= (3 if main.world.friend else 1):
		close()
		return
	_leaf += 1
	_write_page()


func _write_page() -> void:
	var who: CatMind = main.mind if _leaf < 2 else main.world.friend
	_lines = []
	if _leaf % 2 == 1:
		_title.text = "%s: about %s" % [Senses._first(who.whose), who.feelings.your_name()]
		_text.text = about_you_page(who._with_you)
	else:
		_title.text = "Notebook" if _leaf == 0 else "The back of the notebook. It smells like raccoon."
		_text.text = notebook_page(who.feelings, 9)
		var kept := who.errand.told() + who.craze.told() + who.quirks.told()
		if not kept.is_empty():
			_text.text += "\n\n" + "\n".join(kept)
		var no_more := who.nose.left_alone(main.world.days.today)
		if not no_more.is_empty():
			_text.text += "\n\nI don't go there anymore: " + ", ".join(PackedStringArray(no_more.map(func(r: Array) -> String: return "%s (%s)" % r))) + "."
	_page.reset_size()


## Whose pages about you are open, or null.
func about_you() -> WithYou:
	return (main.mind if _leaf == 1 else main.world.friend)._with_you if _open and _leaf % 2 == 1 else null


func about_you_page(w: WithYou) -> String:
	var out := PackedStringArray()
	for line in w.told(_lines):
		out.append("%d   %s" % [out.size() + 1, line])
	if out.is_empty():
		out.append("I don't know much about you yet.")
	if not w.answers.is_empty():
		out.append("")
		for a: Array in w.answers.slice(-4):
			out.append("I asked: \"%s\"  You said: %s." % a)
	var words := w.heard.in_the_notebook()
	if not words.is_empty():
		out.append("")
		out.append_array(words)
	var fur := w._m.petting.told()
	if not fur.is_empty():
		out.append("")
		out.append_array(fur)
	out.append("\n1 to 9   rub out a line        0   rub out everything about you")
	return "\n".join(out)


## It's about you, so you decide what stays.
func rub_out(number: int) -> void:
	var w := about_you()
	if w == null:
		return
	if number == 0:
		w.forget_you()
	elif number <= _lines.size():
		w.forget_belief(_lines[number - 1])
	_write_page()


func open() -> void:
	if _target.is_empty():
		return
	if _target.has("computer"):
		sit_down(_target.computer)
		return
	_open = true
	if _target.has("notebook"):
		_leaf = 0
		_write_page()
	else:
		_title.text = _target.name
		_text.text = story(_target.item)
	_page.visible = true
	_page.reset_size()


## Your own hand on a thing. If it needs something, that's what you do.
func touch() -> void:
	if not _target.has("item") or not Life.answers_to_touch(_target.item):
		return
	main.world.life.touch(_target.item)
	if Pastime.is_due(_target.item):
		(main.world.friend if main.world.friend and World.maker_of(_target.item) != "cat" else main.mind)._practice.you_did(_target.item)
		return
	if _target.item.has("needs"):
		var well := Life.wellbeing(_target.item, Pastime.now())
		_target.item.needs.last = Pastime.now()
		var who: CatMind = main.world.friend if main.world.friend and World.maker_of(_target.item) != "cat" else main.mind
		who.you_tended(_target.item, well)


func notebook_page(f: Feelings, count: int) -> String:
	var lines := PackedStringArray()
	for note: Dictionary in f.notes.slice(-count):
		lines.append(note.text)
	if not f.wonders.is_empty():
		lines.append("")
		lines.append("Still wondering:")
		for w: Dictionary in f.wonders.slice(-3):
			lines.append("   " + w.q)
	return "\n".join(lines)


func story(item: Dictionary) -> String:
	if item.type == "furniture":
		return "So this feels more like home."
	if World.maker_of(item) == "you":
		return your_story(item)
	var lines := PackedStringArray([item.get("why", "I don't remember why I made this.")])
	if item.has("verdict"):
		lines.append(item.verdict)
	if item.has("here"):
		lines.append(item.here)
	if item.has("making"):
		lines.append_array(Pastime.told(item))
	if item.has("chart"):
		lines.append(Chart.told(item.chart))
	lines.append_array(Life.told(item, main.world.live))
	var fond: float = item.fondness
	lines.append("I love it." if fond > 0.8 else ("I like it." if fond > 0.5 else ("It's all right." if fond > 0.25 else "I'd rather not look at it.")))
	if item.care < 0.4 and fond > 0.5:
		lines.append("I haven't thought about it in a while.")
	var who := World.maker_of(item)
	if item.get("helper", who) != who:
		lines.append("The %s helped." % item.helper)
	if item.get("held", who) != who:
		lines.append("The %s has it now." % item.held)
	if main.world.friend: # otherwise there's only one it could be
		lines.append("\n(the %s)" % who)
	return "\n".join(lines)


## Something you made, and what they wrote about it.
func your_story(item: Dictionary) -> String:
	var lines := PackedStringArray(["You made this."])
	var seen: Dictionary = item.get("seen", {})
	for who: String in seen:
		lines.append("\n%s\n(the %s)" % [seen[who].says, who])
	if seen.is_empty():
		lines.append("Nobody has seen it yet.")
	lines.append("\nX   take it away")
	return "\n".join(lines)


func _find_target() -> void:
	_target = {}
	var player: Player = main.player
	var here := Vector2(player.position.x, player.position.z)
	var facing := -Vector2(player.global_basis.z.x, player.global_basis.z.z).normalized()
	if player.seated:
		return
	var computer: Computer = main.world.computer
	for side in 4:
		var seat := computer.seat(side, 2.9).origin
		if here.distance_to(Vector2(seat.x, seat.z)) < 1.6 and facing.dot((Vector2(computer.position.x, computer.position.z) - here).normalized()) > 0.6:
			_target = {"computer": side, "spot": computer.face_of(side)}
			return
	var best := NEAR
	for solid: Node in get_tree().get_nodes_in_group("solids"):
		if solid is Furniture and solid.kind == "notebook":
			var to := Vector2(solid.global_position.x, solid.global_position.z) - here
			if to.length() < best and facing.dot(to.normalized()) > 0.75:
				best = to.length()
				_target = {"notebook": true, "spot": solid.global_position + Vector3(0, 1.1, 0)}
	for item: Dictionary in main.world.items:
		var area := World.area_of(item)
		var close_by := here.clamp(area.position, area.end)
		var to := area.get_center() - here
		if here.distance_to(close_by) < best and facing.dot(to.normalized()) > 0.8:
			best = here.distance_to(close_by)
			_target = {"item": item, "name": Senses._first(World.name_of(item))} if item.get("kind", "") != "notebook" else {"notebook": true, "spot": Vector3(item.at[0], 1.1, item.at[1])}
	var straight: Dictionary = main.carrying.aimed() if main.carrying else {}
	if not straight.is_empty(): # what you look at counts more than what is next to you
		_target = {"item": straight, "name": Senses._first(World.name_of(straight))}


func meters(who: CatMind) -> String:
	var f := who.feelings
	var out := "%s  %s   doing: %s   lived %d min\n" % [who.whose.to_upper(), f.mood(), who.doing, f.age / 60.0]
	for group: Array in [["now", f.now, true], ["who it is", f.who, true], ["about you", f.you, false], ["about the " + f.kin, f.them, false], ["taste", f.taste, true], ["used to", f.habits, false], ["practice", f.practice, false]]:
		out += "\n%s\n" % group[0]
		for key: String in group[1]:
			var v: float = group[1][key]
			var at := roundi((v * 0.5 + 0.5 if group[2] else v) * 14.0)
			out += "  %-10s %s %+.2f\n" % [key, "-".repeat(at) + "|" + "-".repeat(14 - at), v]
	var names: Array = f.subjects.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return f.subjects[a].interest > f.subjects[b].interest)
	out += "\non its mind: %s\n" % ", ".join(PackedStringArray(names.slice(0, 4)))
	if f.obsession != "":
		out += "can't let go of: %s\n" % f.obsession
	if not who._imagining.plays.is_empty():
		out += "plays: %s\n" % ", ".join(PackedStringArray(who._imagining.plays.keys().map(func(n: String) -> String: return "%s (%d times)" % [n, who._imagining.plays[n].times])))
	if not who._practice.record.is_empty():
		out += "does: %s\n" % ", ".join(PackedStringArray(who._practice.record.keys().map(func(n: String) -> String: return "%s (%d done)" % [n, who._practice.record[n].runs])))
	var book: Dictionary = main.world.visitors.book
	if not book.is_empty():
		out += "came by: %s\n" % ", ".join(PackedStringArray(book.keys().slice(-4).map(func(n: String) -> String: return "small %s (%d%s)" % [n, book[n].times, ", " + book[n].from if book[n].from != "" else ""])))
	var games: Dictionary = main.world.playing.record.get(who.whose, {})
	if not games.is_empty():
		out += "plays with others: %s\n" % ", ".join(PackedStringArray(games.keys().slice(-4).map(func(n: String) -> String: return "%s (won %d of %d)" % [n, games[n].won, games[n].played])))
	if not Feast.known.is_empty():
		out += "special days: %s\n" % ", ".join(PackedStringArray(Feast.known.keys().slice(-4).map(func(n: String) -> String: return "%s (%s)" % [n, Feast.date_of(Feast.known[n]).trim_prefix("on ")])))
	var ways := PackedStringArray()
	for way: String in who.tried_ways():
		ways.append("%s %d/%d" % [way, who.tried_ways()[way].worked, who.tried_ways()[way].tried])
	if not ways.is_empty():
		out += "ways that worked: %s\n" % ", ".join(ways)
	out += "\nwhy\n"
	for reason: Dictionary in f.reasons.slice(-7):
		var parts := PackedStringArray()
		for key: String in reason.changes:
			parts.append("%s %+.2f" % [key, reason.changes[key]])
		out += "  %s: %s\n" % [reason.cause, ", ".join(parts)]
	return out
