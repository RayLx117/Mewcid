class_name Journal
extends CanvasLayer
## What you can read: the cat's notebook, the story of a thing you stand in front of, and
## (F3) every feeling with its reasons, for checking that they make sense. Also your own turn at the
## word of the day.

const NEAR := 2.6

var _hint: Label
var _page: PanelContainer
var _title: Label
var _text: RichTextLabel
var _meters: Label
var _whys: Label
var _target := {}       # what E would read now
var _open := false

@onready var main: Node3D = get_parent()


func _ready() -> void:
	layer = 2
	_hint = _label(18)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.position.y -= 70
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(_hint)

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
	_hint.visible = not _open and not _target.is_empty() and not main.panel.visible
	if _hint.visible:
		_hint.text = "E   " + ("read its notebook" if _target.has("notebook") else ("play the word of today" if _target.has("puzzle") else _target.name))
	if _open and (_target.is_empty() or _target.has("puzzle")):
		close()
	if _meters.visible:
		var both := meters().split("\non its mind")
		_meters.text = both[0]
		_whys.text = "on its mind" + both[1]
		_whys.position.x = 330


func _unhandled_input(event: InputEvent) -> void:
	if main.player.seated:
		_at_the_keys(event)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_E: close() if _open else open()
			KEY_F3:
				_meters.visible = not _meters.visible
				_whys.visible = _meters.visible


func sit_down() -> void:
	var player: Player = main.player
	var computer: Computer = main.world.computer
	player.seated = true
	computer.screen.you_play = true
	computer.screen.your_word = ""
	_hint.visible = false
	var at := computer.seat(1, 2.75).origin
	var to := computer.face_of(1) - at - Vector3(0, player.camera.position.y, 0)
	var turn := player.rotation.y + angle_difference(player.rotation.y, atan2(-to.x, -to.z))
	var glide := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	glide.tween_property(player, "position", at, 0.5)
	glide.tween_property(player, "rotation:y", turn, 0.5)
	glide.tween_property(player, "pitch", atan2(to.y, Vector2(to.x, to.z).length()), 0.5)


func stand_up() -> void:
	main.player.seated = false
	main.world.computer.screen.you_play = false


func _at_the_keys(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed):
		return
	get_viewport().set_input_as_handled() # these keys are for the puzzle and nothing else
	var puzzle: WordPuzzle = main.world.puzzle
	var screen: ComputerScreen = main.world.computer.screen
	match event.keycode:
		KEY_ESCAPE: stand_up()
		KEY_BACKSPACE: puzzle.you_erase()
		KEY_ENTER, KEY_KP_ENTER:
			if event.echo:
				return
			var was := puzzle.is_done(puzzle.yours)
			screen.your_word = puzzle.you_try()
			if puzzle.is_done(puzzle.yours) and not was:
				main.mind.you_finished_the_puzzle()
		_:
			var letter := String.chr(event.unicode).to_lower() if event.unicode > 0 else ""
			if letter.length() == 1 and letter >= "a" and letter <= "z":
				puzzle.you_type(letter)
				screen.your_word = ""
				screen.press()


func close() -> void:
	_open = false
	_page.visible = false


func open() -> void:
	if _target.is_empty():
		return
	if _target.has("puzzle"):
		sit_down()
		return
	_open = true
	if _target.has("notebook"):
		_title.text = "Notebook"
		_text.text = notebook_page(9)
	else:
		_title.text = _target.name
		_text.text = story(_target.item)
	_page.visible = true
	_page.reset_size()


func notebook_page(count: int) -> String:
	var f: Feelings = main.world.feelings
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
	var lines := PackedStringArray([item.get("why", "I don't remember why I made this.")])
	if item.has("verdict"):
		lines.append(item.verdict)
	if item.has("here"):
		lines.append(item.here)
	var fond: float = item.fondness
	lines.append("I love it." if fond > 0.8 else ("I like it." if fond > 0.5 else ("It's all right." if fond > 0.25 else "I'd rather not look at it.")))
	if item.care < 0.4 and fond > 0.5:
		lines.append("I haven't thought about it in a while.")
	return "\n".join(lines)


func _find_target() -> void:
	_target = {}
	var player: Player = main.player
	var here := Vector2(player.position.x, player.position.z)
	var facing := -Vector2(player.global_basis.z.x, player.global_basis.z.z).normalized()
	if player.seated:
		return
	var computer: Computer = main.world.computer
	var stool := computer.seat(1, 2.9).origin
	if here.distance_to(Vector2(stool.x, stool.z)) < 1.5 and facing.dot((Vector2(computer.position.x, computer.position.z) - here).normalized()) > 0.6:
		_target = {"puzzle": true}
		return
	var best := NEAR
	for solid: Node in get_tree().get_nodes_in_group("solids"):
		if solid is Furniture and solid.kind == "notebook":
			var to := Vector2(solid.global_position.x, solid.global_position.z) - here
			if to.length() < best and facing.dot(to.normalized()) > 0.75:
				best = to.length()
				_target = {"notebook": true}
	for item: Dictionary in main.world.items:
		var area := World.area_of(item)
		var close_by := here.clamp(area.position, area.end)
		var to := area.get_center() - here
		if here.distance_to(close_by) < best and facing.dot(to.normalized()) > 0.8:
			best = here.distance_to(close_by)
			_target = {"item": item, "name": Senses._first(World.name_of(item))}


func meters() -> String:
	var f: Feelings = main.world.feelings
	var out := "%s   doing: %s   lived %d min\n" % [f.mood().to_upper(), main.mind.doing, f.age / 60.0]
	for group: Array in [["now", f.now, true], ["who it is", f.who, true], ["about you", f.you, false], ["taste", f.taste, true], ["used to", f.habits, false], ["practice", f.practice, false]]:
		out += "\n%s\n" % group[0]
		for key: String in group[1]:
			var v: float = group[1][key]
			var at := roundi((v * 0.5 + 0.5 if group[2] else v) * 14.0)
			out += "  %-10s %s %+.2f\n" % [key, "-".repeat(at) + "|" + "-".repeat(14 - at), v]
	var names: Array = f.subjects.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return f.subjects[a].interest > f.subjects[b].interest)
	out += "\non its mind: %s\n\nwhy\n" % ", ".join(PackedStringArray(names.slice(0, 4)))
	for reason: Dictionary in f.reasons.slice(-7):
		var parts := PackedStringArray()
		for key: String in reason.changes:
			parts.append("%s %+.2f" % [key, reason.changes[key]])
		out += "  %s: %s\n" % [reason.cause, ", ".join(parts)]
	return out
