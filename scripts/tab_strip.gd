class_name TabStrip
extends Control
## The row of tabs above the address, like in any browser.

const WIDEST := 190.0
const PLUS := 34.0

var _web: Web
var _who := ""
var _wide := 0.0


func _init(web: Web) -> void:
	_web = web
	size = Vector2(Web.VIEW.x, Web.TABS)
	web.tabs.changed.connect(func(who: String) -> void:
		if who == _web.in_use:
			write.call_deferred())


func write() -> void:
	for old in get_children():
		remove_child(old)
		old.queue_free()
	_who = _web.in_use
	var bed := ColorRect.new()
	bed.color = Color("0d1426")
	bed.size = size
	bed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bed)
	if _who == "":
		return
	var all := _web.tabs.of(_who)
	_wide = minf((size.x - PLUS - 8.0) / maxi(all.size(), 1), WIDEST)
	var front := _web.tabs.now(_who)
	for i in all.size():
		var t: Dictionary = all[i]
		var is_front := is_same(t, front)
		var back := ColorRect.new()
		back.color = Color("18223c") if is_front else Color("111a31")
		back.position = Vector2(4 + i * _wide, 3)
		back.size = Vector2(_wide - 2, size.y - 3)
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(back)
		var title: String = Surfing.short_title(t.title) if t.title != "" else ("new tab" if Tabs.is_empty(t) else Page.host_of(t.address))
		var b := _button(title, Rect2(4 + i * _wide, 3, _wide - 28, size.y - 5), func() -> void: _web.go_to_tab(i))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_color_override("font_color", Color("e9f1ff") if is_front else Color("8b98bd"))
		var x := _button("x", Rect2(4 + (i + 1) * _wide - 28, 3, 24, size.y - 5), func() -> void: _web.close_tab(i))
		x.add_theme_color_override("font_color", Color("8b98bd"))
		if Tabs.is_halfway(t): # how much of the film it has seen
			var line := ColorRect.new()
			line.color = Color("ff8fc4")
			line.position = Vector2(4 + i * _wide, size.y - 2)
			line.size = Vector2((_wide - 2) * t.past / (t.past + t.left), 2)
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(line)
	_button("+", Rect2(6 + all.size() * _wide, 3, PLUS - 6, size.y - 5), func() -> void: _web.new_tab())


## Where one points at it, in the view's own places. what: "tab", "x" or "+".
func spot_of(i: int, what := "tab") -> Vector2:
	var all := _web.tabs.of(_web.in_use).size()
	_wide = minf((size.x - PLUS - 8.0) / maxi(all, 1), WIDEST)
	match what:
		"x": return Vector2(4 + (i + 1) * _wide - 16, size.y * 0.5 + 1)
		"+": return Vector2(6 + all * _wide + 14, size.y * 0.5 + 1)
	return Vector2(4 + (i + 0.4) * _wide, size.y * 0.5 + 1)


func _button(text: String, where: Rect2, does: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.clip_text = true
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 14)
	for state: String in ["normal", "hover", "pressed"]:
		var none := StyleBoxEmpty.new()
		none.content_margin_left = 7
		b.add_theme_stylebox_override(state, none)
	b.position = where.position
	b.size = where.size
	b.custom_minimum_size = where.size
	b.pressed.connect(does)
	add_child(b)
	return b
