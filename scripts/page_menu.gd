class_name PageMenu
extends Control
## What opens when you click a page with the right button: what can be done with the thing under your pointer. See web/under.js.

signal chosen(does: Callable)

const WIDE := 356.0
const HIGH := 34.0


## rows: [words, what happens, a color or null] each. [] draws a line.
func _init(at: Vector2, rows: Array) -> void:
	size = Vector2(Web.VIEW)
	mouse_filter = Control.MOUSE_FILTER_STOP # a click beside it closes it
	var high := rows.reduce(func(sum: float, r: Array) -> float: return sum + (HIGH if not r.is_empty() else 9.0), 12.0) as float
	var bed := Panel.new()
	var look := StyleBoxFlat.new()
	look.bg_color = Color("131d35")
	look.border_color = Color("55648f")
	look.set_border_width_all(2)
	bed.add_theme_stylebox_override("panel", look)
	bed.size = Vector2(WIDE, high)
	bed.position = Vector2(clampf(at.x, 4.0, size.x - WIDE - 4.0), clampf(at.y, 4.0, size.y - high - 4.0))
	add_child(bed)
	var y := 6.0
	for r: Array in rows:
		if r.is_empty():
			var line := ColorRect.new()
			line.color = Color("35436b")
			line.position = Vector2(10, y + 4)
			line.size = Vector2(WIDE - 20, 1)
			bed.add_child(line)
			y += 9.0
			continue
		var b := Button.new()
		b.text = r[0]
		b.flat = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(8, y)
		b.size = Vector2(WIDE - 16, HIGH)
		b.add_theme_font_size_override("font_size", 18)
		if r.size() > 2 and r[2] is Color:
			b.add_theme_color_override("font_color", r[2])
		b.pressed.connect(func() -> void: chosen.emit(r[1]))
		bed.add_child(b)
		y += HIGH


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		accept_event()
		chosen.emit(Callable())
