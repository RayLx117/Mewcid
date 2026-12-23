class_name PagePicker
extends Control
## Over the page you're on, after you pressed the printer in the bar: every picture on it lights up under your pointer. Click one, or
## draw a frame around any piece of the page. 3D files the page leads to are listed at the bottom.

signal cut_out(at: Rect2, name: String) # on the page
signal picked(address: String, name: String)
signal left

const LINE := Color("ffd36b")

var page: Page
var _from := Vector2(-1, -1)
var _to := Vector2.ZERO
var _here := Rect2()             # the picture under the pointer
var _called := ""
var _hint: Label


func _init() -> void:
	position = Vector2(0, Web.BAR)
	size = Vector2(Web.SIZE)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_CROSS
	var bed := ColorRect.new()
	bed.color = Color("18223ce6")
	bed.position = Vector2(0, size.y - 46)
	bed.size = Vector2(size.x, 46)
	add_child(bed)
	_hint = SoftUi.label(bed, 20)
	_hint.position = Vector2(14, 10)
	_hint.text = "click a picture, or draw a frame around something"
	var b := Button.new()
	b.text = "never mind"
	b.focus_mode = Control.FOCUS_NONE
	b.position = Vector2(size.x - 154, 5)
	b.size = Vector2(146, 36)
	b.pressed.connect(func() -> void: left.emit())
	bed.add_child(b)


## What is on it, as soon as somebody had a look.
func show_page(p: Page) -> void:
	page = p
	var y := size.y - 46.0
	for f: Dictionary in p.files.filter(func(f: Dictionary) -> bool: return f.kind == "shape").slice(0, 5):
		y -= 42.0
		var name: String = f.words if f.words.strip_edges().length() > 2 else f.to.get_slice("?", 0).get_file().uri_decode()
		var b := Button.new()
		b.text = "3D file: " + name.left(44)
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(8, y)
		b.size = Vector2(520, 38)
		b.clip_text = true
		b.pressed.connect(func() -> void: picked.emit(f.to, name))
		add_child(b)


func _under(p: Vector2) -> void:
	_here = Rect2()
	_called = ""
	for one: Dictionary in page.pictures if page else []:
		var r: Rect2 = (one.at as Rect2).intersection(Rect2(Vector2.ZERO, size - Vector2(0, 46)))
		if r.has_point(p) and r.get_area() > 900.0 and (not _here.has_area() or r.get_area() < _here.get_area()):
			_here = r
			_called = one.words


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_to = event.position
		_under(event.position)
		queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_from = event.position
			_to = event.position
		elif _from.x >= 0.0:
			_to = event.position
			var drawn := Rect2(_from, Vector2.ZERO).expand(_to).intersection(Rect2(Vector2.ZERO, size))
			_from = Vector2(-1, -1)
			_under(event.position)
			queue_redraw()
			if minf(drawn.size.x, drawn.size.y) >= 24.0:
				cut_out.emit(drawn, _name_near(drawn))
			elif _here.has_area():
				cut_out.emit(_here, _called)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		left.emit()
	accept_event()


## A frame around most of a picture is about that picture.
func _name_near(r: Rect2) -> String:
	var best := ""
	var most := 0.3
	for one: Dictionary in page.pictures if page else []:
		var both := (one.at as Rect2).intersection(r).get_area() / maxf((one.at as Rect2).merge(r).get_area(), 1.0)
		if both > most:
			most = both
			best = one.words
	return best


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.08, 0.2, 0.28))
	for one: Dictionary in page.pictures if page else []:
		if (one.at as Rect2).get_area() > 900.0:
			draw_rect(one.at, Color(LINE, 0.35), false, 2.0)
	if _from.x >= 0.0:
		draw_rect(Rect2(_from, Vector2.ZERO).expand(_to), LINE, false, 4.0)
	elif _here.has_area():
		draw_rect(_here, Color(LINE, 0.12))
		draw_rect(_here, LINE, false, 4.0)
