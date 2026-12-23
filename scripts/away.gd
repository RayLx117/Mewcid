class_name Away
extends CanvasLayer
## Life goes on while the game is closed. When you come back after a while, the animals quickly live through some
## of the time you missed, without anyone watching, and you see what they wrote about it. Then you walk in.
##
## It isn't all of it: a night isn't worth ten hours of building, they slept, too. Nothing from the web happens in
## this time, only what they already know.

signal over

const PER_HOUR := 8.0         # minutes they live for each hour you were gone
const LEAST := 10.0
const MOST := 60.0            # minutes
const EACH_FRAME := 45        # milliseconds of work between two pictures
const LINE_EVERY := 0.95
const DARK := Color("0d1426")
const INK := Color("e9f1ff")

var main: Node3D
var steps := 0                # still to live
var lived := 0

var _lines: Array[Label] = []
var _list: VBoxContainer
var _bar: ColorRect
var _all := 1
var _next := 0.0
var _said := {}
var _newest := -1            # the newest thing there was


static func minutes_for(hours: float) -> float:
	return clampf(hours * PER_HOUR, LEAST, MOST)


func _init(the_main: Node3D, hours: float) -> void:
	main = the_main
	layer = 50
	steps = int(minutes_for(hours) * 60.0 / CatMind.STEP)
	_all = steps
	var back := ColorRect.new()
	back.color = DARK
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var name := Menu.Name.new()
	name.dot = 10.0
	name.position = Vector2(Menu.LEFT, 58)
	add_child(name)
	var middle := CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(760, 420)
	_list.alignment = BoxContainer.ALIGNMENT_CENTER
	_list.add_theme_constant_override("separation", 14)
	middle.add_child(_list)
	var title := _label("You were gone for %s." % how_long(hours), 26)
	title.modulate.a = 0.95
	_list.add_child(title)
	_bar = ColorRect.new()
	_bar.color = Color("7fe0d0")
	_bar.custom_minimum_size = Vector2(0, 3)
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_list.add_child(_bar)
	var hint := _label("Any key: go in now", 14)
	hint.modulate.a = 0.45
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 36)
	add_child(hint)


static func how_long(hours: float) -> String:
	if hours < 1.5:
		return "an hour"
	return "%d hours" % roundi(hours) if hours < 36.0 else "%d days" % roundi(hours / 24.0)


func _label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", INK)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if size < 24 and size > 15 else TextServer.AUTOWRAP_OFF
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return l


func _ready() -> void:
	var world: World = main.world
	for item in world.items:
		_newest = maxi(_newest, int(item.id))
	world.you_were = main.player.position
	world.services.asleep = true
	get_viewport().disable_3d = true # nobody sees it, so it needn't be drawn
	world.live.set_process(false)
	world.mailbox.set_process(false)
	main.player.seated = true
	main.player.position = Vector3(5000, 0, 5000) # nobody is there to see it
	for who in _minds():
		who.set_process(false)
	world.strain.set_process(false)


func _exit_tree() -> void:
	get_viewport().disable_3d = false


func _minds() -> Array[CatMind]:
	var out: Array[CatMind] = [main.mind]
	if main.world.friend:
		out.append(main.world.friend)
	return out


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed():
		steps = 0
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	var until := Time.get_ticks_msec() + EACH_FRAME
	while steps > 0 and Time.get_ticks_msec() < until:
		live(20)
	_bar.custom_minimum_size.x = 760.0 * (1.0 - float(steps) / _all)
	_next -= delta
	if _next <= 0.0:
		_next = LINE_EVERY
		_show_a_line()
	for i in _lines.size():
		_lines[i].modulate.a = move_toward(_lines[i].modulate.a, 0.9 if i >= _lines.size() - 5 else 0.0, delta * 1.5)
	while _lines.size() > 6:
		_lines.pop_front().queue_free()
	if steps <= 0:
		set_process(false)
		finish()


func live(many: int) -> void:
	for i in mini(many, steps):
		for who in _minds():
			who.set_process(false)
			who.tick(CatMind.STEP)
		steps -= 1
		lived += 1


func _show_a_line() -> void:
	var who: CatMind = _minds()[_lines.size() % _minds().size()] if _minds().size() > 1 and randf() < 0.4 else main.mind
	for i in range(who.feelings.notes.size() - 1, maxi(who.feelings.notes.size() - 4, -1), -1):
		var text: String = who.feelings.notes[i].text
		if not _said.has(text):
			_said[text] = true
			var l := _label(text, 18)
			l.custom_minimum_size.x = 760
			l.modulate.a = 0.0
			if who.whose != "cat":
				l.add_theme_color_override("font_color", Color("ffcf9e"))
			_lines.append(l)
			_list.add_child(l)
			return


## What it's proudest of from this time, it wants you to see.
func finish() -> void:
	var world: World = main.world
	main.player.position = world.you_were
	world.you_were = Vector3.INF
	main.player.seated = false
	for who in _minds():
		who._leave_desk()
		var best := {}
		for item in world.items:
			if int(item.id) > _newest and World.maker_of(item) == who.whose and item.has("recipe") and not item.has("unfinished") and item.get("score", 0.0) > maxf(best.get("score", 0.0), 0.4):
				best = item
		who._with_you.made_alone = int(best.id) if not best.is_empty() else -1
	world.save()
	over.emit()
