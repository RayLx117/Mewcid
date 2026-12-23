class_name ShelfList
extends ColorRect
## The list that opens under the address bar: what was kept, and where everyone has been. Like in any browser,
## only that three share it.

signal picked(address: String)
signal shows                  # they should see the page that is open

const WHO := {"": Color("ffd36b"), "you": Color("e9f1ff"), "cat": Color("ff8fc4"), "raccoon": Color("7fe3c4")}

var shelf: Shelf
var beside: SideBySide
var _rows := VBoxContainer.new()
var _scroll := ScrollContainer.new()


func _init(of: Shelf, by: SideBySide = null) -> void:
	shelf = of
	beside = by
	color = Color("131d35")
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 2)
	_scroll.add_child(_rows)
	shelf.changed.connect(_write)
	_write()


func _write() -> void:
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	if beside:
		var show := _button(_rows, "show this page to the cat and the raccoon", Color("ff8fc4"), func() -> void: pass)
		show.pressed.connect(func() -> void:
			show.text = "they'll come and look at it"
			show.disabled = true
			shows.emit())
	if beside and not beside.waiting_for("you").is_empty():
		_head("look at this")
		for p in beside.waiting_for("you"):
			_page(p, false)
	if beside and not beside.ours.is_empty():
		_head("ours")
		for key: String in beside.ours:
			_page(beside.ours[key].merged({"by": ""}), false)
	_head("kept")
	if shelf.kept.is_empty():
		_line("nothing yet. the ribbon next to the address keeps a page.", Color("8794b5"))
	for m in shelf.kept.slice(0, 100):
		_page(m, true)
	_head("lately")
	for v in shelf.lately.slice(0, 40):
		_page(v, false)
	if not shelf.lately.is_empty():
		_button(_rows, "forget where everyone has been", Color("8794b5"), shelf.forget_lately)


func _head(text: String) -> void:
	_line(text, Color("ffd36b"), 18)


func _line(text: String, tint: Color, size := 14) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", tint)
	label.add_theme_font_size_override("font_size", size)
	_rows.add_child(label)


func _button(to: Node, text: String, tint: Color, does: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.add_theme_color_override("font_color", tint)
	b.add_theme_font_size_override("font_size", 15)
	b.pressed.connect(does, CONNECT_DEFERRED) # the row may be gone afterwards
	to.add_child(b)
	return b


func _page(m: Dictionary, is_kept: bool) -> void:
	var row := HBoxContainer.new()
	_rows.add_child(row)
	var title := _button(row, m.title, WHO.get(m.by, Color.WHITE), func() -> void: picked.emit(m.address))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.tooltip_text = m.address.left(120)
	var by := Label.new()
	by.text = told(m)
	by.add_theme_color_override("font_color", Color("8794b5"))
	by.add_theme_font_size_override("font_size", 20)
	row.add_child(by)
	if is_kept:
		_button(row, "x", Color("8794b5"), func() -> void: shelf.drop(m.address)).custom_minimum_size.x = 26


## Whose it is, and what the others thought of it.
static func told(m: Dictionary) -> String:
	if m.by == "":
		return "all three"
	var out := PackedStringArray(["you" if m.by == "you" else "the " + m.by])
	for who: String in m.get("seen", {}):
		if who != m.by:
			var liking: float = m.seen[who]
			out.append("the %s %s" % [who, "loved it" if liking > 0.75 else ("liked it" if liking > 0.5 else ("read it" if liking > 0.25 else "didn't care"))])
	return ", ".join(out)
