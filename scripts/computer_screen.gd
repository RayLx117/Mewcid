@tool
class_name ComputerScreen
extends Control
## What the big computer shows while nobody uses it: the time and the date. When someone does, its
## screens show the web instead, see web.gd. Drawn in big pixels a few times a second, so it costs
## almost nothing.

signal changed

const SIZE := Vector2i(400, 240)
const EVERY := 0.2 # seconds between pictures
const INK := Color("e9f1ff")
const DARK := Color("0d1426")
const WEEK := ["SUNDAY", "MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY", "SATURDAY"]
const MONTHS := ["JANUARY", "FEBRUARY", "MARCH", "APRIL", "MAY", "JUNE", "JULY", "AUGUST", "SEPTEMBER", "OCTOBER", "NOVEMBER", "DECEMBER"]

var _since := 1.0
var _clock := 0.0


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


## Slow drifting squares, and the time.
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), DARK)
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
	_middle("%02d%s%02d" % [now.hour, dots, now.minute], 82, INK, 8)
	_middle("%s, %s %d" % [WEEK[now.weekday], MONTHS[now.month - 1], now.day], 158, INK.darkened(0.25), 2)


static func _wide(letter: String) -> float:
	return 4.0 if letter in ".,!':" else 6.0


func _middle(text: String, y: float, color: Color, dot := 1) -> void:
	var wide := 0.0
	for letter in text:
		wide += _wide(letter) * dot
	var at := Vector2(SIZE.x * 0.5 - wide * 0.5, y).floor()
	for letter in text:
		var rows: Array = Words.FONT.get(letter, [])
		for j in rows.size():
			for i in 5:
				if int(rows[j]) & (16 >> i):
					draw_rect(Rect2(at + Vector2(i, j) * dot, Vector2(dot, dot)), color)
		at.x += _wide(letter) * dot
