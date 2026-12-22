@tool
class_name ComputerScreen
extends Control
## Everything the big computer shows: one picture for the four giant screens, and a small one for
## each terminal. Drawn in big pixels a few times a second, so it costs almost nothing.

signal changed

const BIG := Vector2(400, 240)
const SMALL := Vector2(160, 100)
const SIZE := Vector2i(640, 340)
const EVERY := 0.2 # seconds between pictures
const INK := Color("e9f1ff")
const DIM := Color("5f7096")
const DARK := Color("0d1426")
const PANEL := Color("18223c")
const DAYS := ["SUNDAY", "MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY", "SATURDAY"]
const MONTHS := ["JANUARY", "FEBRUARY", "MARCH", "APRIL", "MAY", "JUNE", "JULY", "AUGUST", "SEPTEMBER", "OCTOBER", "NOVEMBER", "DECEMBER"]

## For the map: where things are, in metres from the computer, and their color. See world.gd.
var things: Callable
## What is being looked at: {"title", "text", "picture"}, or nothing.
var page := {}

## What the cat has typed, and whether it has been told that this is nothing.
var typed := ""
var answered := false

var _since := 1.0
var _clock := 0.0
var _opened := 0.0


## Where a screen is in the whole picture. -1 is the giant one.
static func part(side: int) -> Rect2:
	var all := Vector2(SIZE)
	return Rect2(Vector2.ZERO, BIG / all) if side < 0 else Rect2(Vector2(side * SMALL.x, BIG.y) / all, SMALL / all)


func show_page(title: String, text: String, picture: Image) -> void:
	page = {"title": title, "text": text, "picture": ImageTexture.create_from_image(picture)}
	_opened = _clock


func close_page() -> void:
	page = {}


func type(letter: String) -> void:
	if answered:
		typed = ""
		answered = false
	typed += letter
	_since = EVERY # show it right away


func answer() -> void:
	answered = true


func leave() -> void:
	typed = ""
	answered = false


func _ready() -> void:
	size = SIZE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	_clock += delta
	_since += delta
	if _since >= EVERY:
		_since = 0.0
		queue_redraw()
		changed.emit()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), DARK)
	if typed != "":
		_draw_typing()
	elif page.is_empty():
		_standby()
	else:
		_draw_page()
	var corner := Vector2(0, BIG.y)
	for side in 4:
		draw_set_transform(corner + Vector2(side * SMALL.x, 0))
		var tint := Computer.SIDES[side]
		draw_rect(Rect2(Vector2.ZERO, SMALL), DARK)
		draw_rect(Rect2(0, 0, SMALL.x, 15), tint.darkened(0.72))
		_write(["LOOK", "PLAY", "MAP", "DAYS"][side], Vector2(6, 4), tint)
		_write("-" if fmod(_clock + side, 2.0) < 1.0 else "", Vector2(146, 4), tint)
		match side:
			0: _look_side(tint)
			1: _play_side(tint)
			2: _map_side(tint)
			3: _days_side(tint)
	draw_set_transform(Vector2.ZERO)


# --- The giant screen ---------------------------------------------------------------------

## Nobody is using it: slow drifting squares, and the time.
func _standby() -> void:
	for i in 26:
		var h := hash(i * 7919)
		var wide := 24.0 + 12.0 * (h % 6)
		var x := fposmod((h / 7) % 520 + _clock * (2.0 + h % 5), 520.0) - 60.0
		var y := 12.0 * ((h / 5) % 20)
		var c: Color = Computer.SIDES[h % 4]
		c.a = 0.07 + 0.08 * (0.5 + 0.5 * sin(_clock * 0.4 + i))
		draw_rect(Rect2(floorf(x / 4.0) * 4.0, y, wide, 12.0 + 12.0 * (h % 3)), c)
	var now := Time.get_datetime_dict_from_system()
	var dots := ":" if fmod(_clock, 2.0) < 1.0 else " "
	_middle("%02d%s%02d" % [now.hour, dots, now.minute], BIG.x * 0.5, 74, INK, 8)
	_middle("%s, %s %d" % [DAYS[now.weekday], MONTHS[now.month - 1], now.day], BIG.x * 0.5, 150, INK.darkened(0.25), 2)
	_middle("NOBODY IS LOOKING AT ANYTHING", BIG.x * 0.5, 206, DIM, 1)


## The cat is pressing keys.
func _draw_typing() -> void:
	var wide := typed.length() * 36.0
	var x := BIG.x * 0.5 - wide * 0.5
	for i in typed.length():
		_write(typed[i], Vector2(x + i * 36.0, 84), Computer.SIDES[typed.unicode_at(i) % 4], 6)
	if not answered and fmod(_clock, 0.8) < 0.4:
		draw_rect(Rect2(x + wide, 120, 26, 6), INK)
	if answered:
		_middle("THERE IS NO SUCH THING.", BIG.x * 0.5, 158, INK.darkened(0.2), 2)


## What the cat is looking at, typed out as it reads.
func _draw_page() -> void:
	var t := _clock - _opened
	draw_rect(Rect2(0, 0, BIG.x, 26), PANEL)
	for i in 3:
		draw_rect(Rect2(10 + i * 14, 9, 8, 8), Computer.SIDES[i])
	draw_rect(Rect2(60, 5, 280, 16), DARK)
	var asked: String = page.title.to_upper().left(int(t * 9.0))
	_write(asked + ("-" if fmod(t, 0.8) < 0.4 else ""), Vector2(68, 9), INK)
	# The picture comes in from the top, strip by strip.
	var frame := Rect2(12, 44, 150, 150)
	draw_rect(frame, PANEL)
	var loaded := snappedf(clampf(t / 3.0, 0.0, 1.0), 1.0 / 16.0)
	var pic: Texture2D = page.picture
	var inside := frame.grow(-6)
	draw_texture_rect_region(pic, Rect2(inside.position, inside.size * Vector2(1, loaded)), Rect2(Vector2.ZERO, pic.get_size() * Vector2(1, loaded)))
	_write(page.title.to_upper().left(9), Vector2(174, 44), INK, 4)
	var left := int((t - 1.5) * 16.0)
	var y := 88.0
	for line in Words.split(page.text, 18):
		_write(line.left(maxi(left, 0)), Vector2(174, y), INK.darkened(0.12), 2)
		left -= line.length()
		y += 22.0
	# A paw for a pointer, wandering to where it reads.
	var paw := Vector2(230 + 40 * sin(_clock * 0.7), minf(y + 14, 220)).snappedf(2.0)
	for toe: Vector2 in [Vector2(-7, -7), Vector2(-2, -10), Vector2(3, -10), Vector2(8, -7)]:
		draw_rect(Rect2(paw + toe, Vector2(4, 5)), INK)
	draw_rect(Rect2(paw + Vector2(-4, -3), Vector2(12, 9)), INK)


# --- The four terminals -------------------------------------------------------------------

## Asking and finding.
func _look_side(tint: Color) -> void:
	draw_rect(Rect2(14, 38, 132, 18), PANEL)
	draw_rect(Rect2(14, 55, 132, 1), tint)
	var asked: String = typed if page.is_empty() else page.title.to_upper()
	_write(asked + ("-" if fmod(_clock, 1.0) < 0.5 else ""), Vector2(20, 43), INK)
	_middle("WHAT IS..." if page.is_empty() else "FOUND IT.", 80, 72, DIM)


## Its daily puzzles.
func _play_side(tint: Color) -> void:
	for row in 3:
		for i in 5:
			var box := Rect2(40 + i * 16, 28 + row * 16, 14, 14)
			draw_rect(box, tint.darkened(0.55) if row == 0 else PANEL)
			draw_rect(box.grow(-1), DARK)
	_middle("NOT YET", 80, 84, DIM)


## Everything it has made, as seen from above.
func _map_side(tint: Color) -> void:
	var middle := Vector2(80, 57)
	var world: Dictionary = things.call() if things.is_valid() else {"things": [], "parts": [], "reach": 30.0}
	var zoom: float = 42.0 / world.reach # it fits, however big the world gets
	for part: Array in world.parts:
		var c: Color = part[1]
		var box := Rect2(middle + part[0].position * zoom, part[0].size * zoom)
		draw_rect(box, Color(c, 0.18))
		draw_rect(box, Color(c.lightened(0.2), 0.6), false, 1.0)
	draw_rect(Rect2(middle.x - 40, middle.y, 80, 1), PANEL)
	draw_rect(Rect2(middle.x, middle.y - 40, 1, 80), PANEL)
	for thing: Array in world.things:
		draw_rect(Rect2((middle + thing[0] * zoom).round() - Vector2.ONE, Vector2.ONE * thing[2]), thing[1])
	draw_rect(Rect2(middle - Vector2.ONE * 2.0, Vector2.ONE * 5.0), tint if fmod(_clock, 1.6) < 1.1 else INK)


## What day it is, really.
func _days_side(tint: Color) -> void:
	var now := Time.get_datetime_dict_from_system()
	_middle(str(now.day), 44, 36, INK, 5)
	_middle(MONTHS[now.month - 1].left(3), 44, 80, tint)
	for i in 7:
		var on: bool = i == now.weekday
		_write(DAYS[i].left(3), Vector2(96, 22 + i * 10.5).floor(), INK if on else DIM)
		if on:
			draw_rect(Rect2(88, 24 + i * 10.5, 4, 4), tint)


# --- Pixel letters ------------------------------------------------------------------------

func _write(text: String, at: Vector2, color: Color, dot := 1) -> void:
	for letter in text:
		var rows: Array = Words.FONT.get(letter, [])
		for y in rows.size():
			for x in 5:
				if int(rows[y]) & (16 >> x):
					draw_rect(Rect2(at + Vector2(x, y) * dot, Vector2(dot, dot)), color)
		at.x += _wide(letter) * dot


static func _wide(letter: String) -> float:
	return 4.0 if letter in ".,!':" else 6.0


func _middle(text: String, x: float, y: float, color: Color, dot := 1) -> void:
	var wide := 0.0
	for letter in text:
		wide += _wide(letter) * dot
	_write(text, Vector2(x - wide * 0.5, y).floor(), color, dot)
