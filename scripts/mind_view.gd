class_name MindView
extends Control
## A look into its head, while it thinks: the ideas that are awake, and the threads between them. What it does lights up, what it
## reads lights up, and one can see it run on to the next. Below that, the ground as its heart sees it.

const SHOWN := 26
const COLORS := {"do": Color("ffb35c"), "thing": Color("8ee6ff"), "place": Color("a6f2a0")}

var mind: CatMind
var _at := {}                   # name -> Vector2, 0 to 1
var _push := {}
var _names: Array = []
var _new := 0.0
var _font: Font


func _init(of: CatMind, wide: Vector2) -> void:
	mind = of
	custom_minimum_size = wide
	size = wide
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = PixelFont.font()


func _process(delta: float) -> void:
	if mind == null or not is_instance_valid(mind):
		return
	_new -= delta
	if _new <= 0.0:
		_new = 1.5
		_choose()
	_settle(minf(delta, 0.05))
	queue_redraw()


## The ones that are most awake, and those with the thickest threads to them.
func _choose() -> void:
	var web := mind.idea_web
	var worth := {}
	for n: String in web.spots:
		worth[n] = 4.0 * web.spots[n].on + 0.2 * minf(web.spots[n].met, 6.0) + 0.1 * web.spots[n].ties.size() + (0.3 if _names.has(n) else 0.0)
	var all := worth.keys()
	all.sort_custom(func(a: String, b: String) -> bool: return worth[a] > worth[b])
	_names = all.slice(0, SHOWN)
	for n: String in _names:
		if not _at.has(n):
			var by := Vector2(0.5, 0.5)
			for t: String in web.spots[n].ties:
				if _at.has(t):
					by = _at[t]
			_at[n] = (by + Vector2.from_angle(float(hash(n) % 628) / 100.0) * 0.12).clamp(Vector2(0.06, 0.08), Vector2(0.94, 0.92))
	for n: String in _at.keys():
		if not _names.has(n):
			_at.erase(n)


## They push each other away, and the threads pull.
func _settle(delta: float) -> void:
	var web := mind.idea_web
	_push.clear()
	for i in _names.size():
		var a: String = _names[i]
		var by: Vector2 = (Vector2(0.5, 0.5) - _at[a]) * 0.25
		for k in _names.size():
			if i == k:
				continue
			var d: Vector2 = _at[a] - _at[_names[k]]
			d.y *= 1.6 # the words are wide
			var far := maxf(d.length(), 0.02)
			by += d / far * 0.0045 / (far * far) * 0.6
			var t := web.tie(a, _names[k])
			if t > 0.0:
				by -= d * t * 1.6 * clampf(far - 0.16, 0.0, 1.0) * 2.0
		_push[a] = by.limit_length(0.5)
		for k in _names.size(): # no word on top of another
			if i != k:
				var b: String = _names[k]
				var gap := (_at[a] - _at[b]) as Vector2 * size
				var over := (_room(a) + _room(b)) * 0.5 + 10.0 - absf(gap.x)
				if over > 0.0 and absf(gap.y) < 34.0:
					_push[a] += Vector2(signf(gap.x) * 0.15, (1.0 if gap.y > 0.0 or gap.y == 0.0 and i > k else -1.0) * 0.5)
	for n: String in _names:
		_at[n] = (_at[n] + _push[n] * delta * 1.2).clamp(Vector2(0.07, 0.06), Vector2(0.93, 0.94))


func _room(n: String) -> float:
	return _font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, PixelFont.TALL * 2).x


func _draw() -> void:
	if mind == null or not is_instance_valid(mind):
		return
	var web := mind.idea_web
	var wide := size
	draw_rect(Rect2(Vector2.ZERO, wide), Color(0.03, 0.04, 0.09, 0.55))
	if _names.is_empty():
		draw_string(_font, Vector2(20, 40), "nothing in there yet. it has to read and live a little", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 0.5))
		return
	var now := Time.get_ticks_msec() * 0.001
	for i in _names.size():
		for k in range(i + 1, _names.size()):
			var t := web.tie(_names[i], _names[k])
			if t < 0.04:
				continue
			var a: Vector2 = _at[_names[i]] * wide
			var b: Vector2 = _at[_names[k]] * wide
			var on := maxf(web.warmth(_names[i]), web.warmth(_names[k]))
			draw_line(a, b, Color(0.6, 0.75, 1.0, 0.1 + 0.25 * t + 0.4 * on * t), 1.0 + 4.0 * t)
			if on > 0.12: # it runs along there
				var from_a := web.warmth(_names[i]) > web.warmth(_names[k])
				var s := fposmod(now * 0.5 + i * 0.37, 1.0)
				var p := a.lerp(b, s if from_a else 1.0 - s)
				draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), Color(1, 1, 1, 0.75 * minf(on * 2.0, 1.0)))
	for n: String in _names:
		var on := web.warmth(n)
		var c: Color = COLORS.get(web.spots[n]["is"], Color.WHITE)
		var p: Vector2 = (_at[n] * wide).snapped(Vector2(2, 2))
		var big := 7.0 + 2.0 * minf(web.spots[n].met, 5.0) * 0.6 + 12.0 * on
		draw_rect(Rect2(p - Vector2.ONE * (big + 5.0) * 0.5, Vector2.ONE * (big + 5.0)), Color(c, 0.12 + 0.5 * on))
		draw_rect(Rect2(p - Vector2.ONE * big * 0.5, Vector2.ONE * big), c.lerp(Color.WHITE, on * 0.7) * Color(1, 1, 1, 0.55 + 0.45 * minf(on * 3.0, 1.0)))
		var at_size := PixelFont.TALL * 2
		var room := _font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, at_size).x
		draw_string(_font, Vector2(clampf(p.x - room * 0.5, 4.0, wide.x - room - 4.0), p.y - big * 0.5 - 6.0), n, HORIZONTAL_ALIGNMENT_LEFT, -1, at_size, Color(1, 1, 1, 0.45 + 0.55 * minf(on * 3.0, 1.0)))


## The ground as its heart sees it: warm where it was good to be, blue where it wasn't.
class Heart extends Control:
	var mind: CatMind

	func _init(of: CatMind, wide: Vector2) -> void:
		mind = of
		custom_minimum_size = wide
		size = wide
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_delta: float) -> void:
		if Engine.get_process_frames() % 20 == 0:
			queue_redraw()

	func _draw() -> void:
		if mind == null or not is_instance_valid(mind):
			return
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.04, 0.09, 0.55))
		var spots := mind.nerves.heart.spots
		var area := Rect2i(-6, -3, 12, 6)
		for c: Vector2i in spots:
			if absf(spots[c].good) > 0.03:
				area = area.expand(c).expand(c + Vector2i.ONE)
		var one := minf(size.x / area.size.x, size.y / area.size.y)
		var from := (size - Vector2(area.size) * one) * 0.5
		draw_rect(Rect2(from + (Vector2(-1.2, -1.2) - Vector2(area.position)) * one, Vector2.ONE * one * 2.4), Color(0.55, 0.65, 1.0, 0.35)) # the computer
		for c: Vector2i in spots:
			var g: float = spots[c].good
			var warm := Color("ff9d5c").lerp(Color("ffe08a"), clampf(g, 0.0, 1.0)) if g > 0.0 else Color("5c7dff")
			draw_rect(Rect2(from + Vector2(c - area.position) * one + Vector2.ONE, Vector2.ONE * (one - 2.0)), Color(warm, clampf(0.12 + absf(g) * 1.9, 0.05, 0.95)))
		var here := from + (mind._here() / HeartMap.WIDE - Vector2(area.position)) * one
		draw_rect(Rect2(here - Vector2(4, 4), Vector2(8, 8)), Color.WHITE)
