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
const WEEK := ["SUNDAY", "MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY", "SATURDAY"]
const MONTHS := ["JANUARY", "FEBRUARY", "MARCH", "APRIL", "MAY", "JUNE", "JULY", "AUGUST", "SEPTEMBER", "OCTOBER", "NOVEMBER", "DECEMBER"]

## For the map: where things are, in metres from the computer, and their color. See world.gd.
var things: Callable
## What the giant screen shows besides the clock. "kind" is one of
##   wait    a page is on its way: "title"
##   page    "title", "about" (what it is), "lines", "line" (which it's reading), "words" (to light up),
##           "picture", "from" (who wrote it), "liking" 0 to 1
##   offers  where to next: "titles", "at" (which one the paw is on), "picked", "dice"
##   quiet   no answer: "why"
##   puzzle  the word puzzle
var view := {}
## The last few things it looked up, newest last.
var trail: Array = []
var puzzle: WordPuzzle
## You are at the keyboard of the puzzle side.
var you_play := false
var your_word := ""        # what was wrong with it
var streak := 0
var hobbies: Array = []    # [name, days in a row, done today]
## A line under the clock, when there is something to say about today.
var note := ""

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


func bring_up(what: Dictionary) -> void:
	view = what
	_opened = _clock
	_since = EVERY
	if view.get("picture") is Image:
		view.picture = ImageTexture.create_from_image(view.picture)
	if view.get("kind") == "page":
		trail.append(view.title)
		if trail.size() > 4:
			trail.pop_front()


func clear() -> void:
	view = {}


func now() -> float:
	return _clock


## A picture that took a moment to make. Only if it's still that page.
func add_picture(title: String, picture: Image) -> void:
	if view.get("kind") == "page" and view.title == title:
		view.picture = ImageTexture.create_from_image(picture)
		_opened = _clock


func type(letter: String) -> void:
	if answered:
		typed = ""
		answered = false
	typed += letter
	_since = EVERY # show it right away


func press() -> void:
	_since = EVERY


func answer() -> void:
	answered = true


func leave() -> void:
	typed = ""
	answered = false
	view = {}
	_since = EVERY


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
	else:
		match view.get("kind", ""):
			"wait": _draw_wait()
			"page": _draw_page()
			"offers": _draw_offers()
			"quiet": _draw_quiet()
			"puzzle": _draw_puzzle()
			_: _standby()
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
	_middle("%s, %s %d" % [WEEK[now.weekday], MONTHS[now.month - 1], now.day], BIG.x * 0.5, 150, INK.darkened(0.25), 2)
	_middle(note if note != "" else "NOBODY IS LOOKING AT ANYTHING", BIG.x * 0.5, 206, DIM, 1)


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


func _bar(title: String) -> void:
	draw_rect(Rect2(0, 0, BIG.x, 26), PANEL)
	for i in 3:
		draw_rect(Rect2(10 + i * 14, 9, 8, 8), Computer.SIDES[i])
	draw_rect(Rect2(60, 5, 280, 16), DARK)
	_write(title.left(44), Vector2(68, 9), INK)


## Something is on its way: squares fill up.
func _draw_wait() -> void:
	_bar(view.title.to_upper() + ("-" if fmod(_clock, 0.8) < 0.4 else ""))
	var t := _clock - _opened
	for i in 12:
		var on := fmod(t * 7.0, 15.0) > i
		draw_rect(Rect2(104 + i * 16, 118, 12, 12), Computer.SIDES[i % 4] if on else PANEL)
	_middle("LOOKING", BIG.x * 0.5, 146, DIM, 2)


func _draw_quiet() -> void:
	_bar("")
	for i in 9:
		var high := 2.0 + 3.0 * (hash(int(_clock * 3.0) + i * 77) % 3)
		draw_rect(Rect2(128 + i * 16, 104 - high, 12, high * 2.0), DIM)
	_middle("THE LINE IS QUIET", BIG.x * 0.5, 132, INK.darkened(0.2), 2)
	_middle(view.get("why", "").to_upper(), BIG.x * 0.5, 158, DIM)


## What the cat is looking at. The sentence it's on comes in as it reads.
func _draw_page() -> void:
	var t := _clock - _opened
	_bar(view.title.to_upper().left(int(t * 24.0)))
	# The picture comes in from the top, strip by strip, like it used to.
	var frame := Rect2(12, 40, 150, 150)
	draw_rect(frame, PANEL)
	var pic: Texture2D = view.get("picture")
	if pic:
		var loaded := snappedf(clampf(t / 2.4, 0.0, 1.0), 1.0 / 16.0)
		var inside := frame.grow(-5)
		var size_now := pic.get_size() * minf(inside.size.x / pic.get_width(), inside.size.y / pic.get_height())
		var at := inside.position + (inside.size - size_now) * 0.5
		draw_texture_rect_region(pic, Rect2(at, size_now * Vector2(1, loaded)), Rect2(Vector2.ZERO, pic.get_size() * Vector2(1, loaded)))
	# How much it likes this, as a row of squares under the picture.
	for i in 9:
		var full: bool = view.get("liking", 0.0) * 9.0 > i + 0.3
		draw_rect(Rect2(14 + i * 16.5, 198, 13, 7), Computer.SIDES[(i / 3 + 3) % 4] if full else PANEL)
	var title: String = view.title.to_upper()
	var y := 40.0
	if title.length() <= 9:
		_write(title, Vector2(174, y), INK, 4)
		y += 36.0
	elif title.length() <= 12:
		_write(title, Vector2(174, y), INK, 3)
		y += 28.0
	else:
		for line in Words.split(title, 18).slice(0, 2):
			_write(line, Vector2(174, y), INK, 2)
			y += 18.0
		y += 4.0
	_write(view.get("about", "").to_upper().left(36), Vector2(174, y), Computer.SIDES[3])
	y += 16.0
	var lines: Array = view.get("lines", [])
	var n: int = view.get("line", 0)
	if n < lines.size():
		var left := int((_clock - view.get("since", _opened + 0.8)) * 24.0)
		var at := Vector2(174, y)
		for line in Words.split(lines[n], 18).slice(0, int((232.0 - y) / 18.0)):
			_marked(line.left(maxi(left, 0)), line, at)
			if left > 0:
				_paw(at + Vector2(minf(left, line.length()) * 12.0 + 8.0, 14)) if left < line.length() + 4 else null
			left -= line.length()
			at.y += 18.0
		for i in lines.size(): # how far through it is
			draw_rect(Rect2(386 - (lines.size() - i) * 9, 225, 6, 4), INK if i <= n else PANEL)
	_write(view.get("from", ""), Vector2(14, 224), DIM)


## Some words are ways to somewhere else.
func _marked(shown: String, line: String, at: Vector2) -> void:
	_write(shown, at, INK.darkened(0.12), 2)
	for word: String in view.get("words", []):
		var up := word.to_upper()
		var from := line.find(up)
		if from >= 0 and shown.length() >= from + up.length():
			var x := at.x
			for letter in line.left(from):
				x += _wide(letter) * 2.0
			_write(up, Vector2(x, at.y), Computer.SIDES[1], 2)
			draw_rect(Rect2(x, at.y + 15, up.length() * 12 - 2, 1), Computer.SIDES[1].darkened(0.3))


## A paw for a pointer.
func _paw(at: Vector2) -> void:
	at = at.snappedf(2.0).min(BIG - Vector2(14, 10))
	for toe: Vector2 in [Vector2(-7, -7), Vector2(-2, -10), Vector2(3, -10), Vector2(8, -7)]:
		draw_rect(Rect2(at + toe, Vector2(4, 5)), INK)
	draw_rect(Rect2(at + Vector2(-4, -3), Vector2(12, 9)), INK)


## Where to next?
func _draw_offers() -> void:
	_bar("WHERE NOW")
	var titles: Array = view.titles
	for i in titles.size():
		var box := Rect2(24, 46 + i * 46, 352, 38)
		var here: bool = view.at == i
		var c: Color = Computer.SIDES[i % 4]
		draw_rect(box, c.darkened(0.62) if here else PANEL)
		draw_rect(Rect2(box.position, Vector2(5, box.size.y)), c)
		if view.get("picked", false) and here and fmod(_clock, 0.4) < 0.2:
			draw_rect(box, c.darkened(0.2))
		var name: String = titles[i].to_upper()
		if name == "?": # a die, because this one is anything at all
			var face := 1 + hash(int(_clock * 6.0)) % 6
			_die(Rect2(box.position + Vector2(24, 7), Vector2(24, 24)), face)
			_write("ANYTHING", box.position + Vector2(64, 12), INK, 2)
		else:
			_write(name.left(26), box.position + Vector2(24, 12), INK, 2)
		if here:
			_paw(Vector2(box.end.x - 24, box.position.y + 24))


func _die(box: Rect2, face: int) -> void:
	draw_rect(box, INK)
	var spots: Array = [[], [4], [0, 8], [0, 4, 8], [0, 2, 6, 8], [0, 2, 4, 6, 8], [0, 2, 3, 5, 6, 8]][face]
	for s: int in spots:
		draw_rect(Rect2(box.position + Vector2(3 + (s % 3) * 7, 3 + (s / 3) * 7), Vector2(4, 4)), DARK)


# --- The word puzzle ----------------------------------------------------------------------

func _draw_puzzle() -> void:
	draw_rect(Rect2(0, 0, BIG.x, 26), PANEL)
	_write("THE WORD OF TODAY", Vector2(12, 9), INK)
	if streak > 1:
		_write("DAY %d IN A ROW" % streak, Vector2(290, 9), Computer.SIDES[1])
	if puzzle == null:
		return
	# Its letters stay covered while you are still guessing. No peeking.
	var hide := not puzzle.is_done(puzzle.yours) and not puzzle.yours.is_empty()
	_board(puzzle.its, typed_guess, Vector2(200 - 5 * 15, 34), 28, hide)
	if puzzle.is_done(puzzle.its):
		_middle("SOLVED IN %d" % puzzle.its.size() if puzzle.is_won(puzzle.its) else "IT WAS " + ("A SECRET" if hide or puzzle.yours.is_empty() else puzzle.word.to_upper()), 320, 110, Computer.SIDES[0] if puzzle.is_won(puzzle.its) else DIM, 1)


var typed_guess := ""


## Rows of letters. In the right place: a filled square with a paw. Elsewhere: a round one. Not in it: dark.
func _board(list: Array, writing: String, at: Vector2, step: int, hide := false) -> void:
	var dot := maxi(step / 11, 1)
	for row in WordPuzzle.TRIES:
		var guess: String = list[row] if row < list.size() else (writing if row == list.size() and not puzzle.is_done(list) else "")
		var marks := WordPuzzle.marks(guess, puzzle.word) if row < list.size() else PackedByteArray()
		for i in WordPuzzle.LETTERS:
			var box := Rect2(at + Vector2(i * step, row * step), Vector2(step - 2, step - 2))
			var kind := marks[i] if not marks.is_empty() else -1
			match kind:
				WordPuzzle.RIGHT:
					draw_rect(box, Computer.SIDES[0])
					var toe := maxf(floorf(step / 9.0), 1.0)
					for k in 3:
						draw_rect(Rect2(box.position + Vector2(toe + k * toe * 1.5, toe * 0.6), Vector2(toe, toe)), Computer.SIDES[0].lightened(0.5))
				WordPuzzle.ELSEWHERE:
					draw_circle(box.get_center(), box.size.x * 0.5, Computer.SIDES[3])
				WordPuzzle.NOWHERE:
					draw_rect(box, PANEL)
				_:
					draw_rect(box, PANEL)
					draw_rect(box.grow(-1), DARK)
			if i < guess.length():
				var letter := "?" if hide else guess[i].to_upper()
				var wide := 5.0 * dot
				_write(letter, (box.get_center() - Vector2(wide, 7.0 * dot) * 0.5).floor() + Vector2(1 if letter == "I" else 0, 0) * dot, DARK if kind > 0 else INK, dot)


# --- The four terminals -------------------------------------------------------------------

## Asking and finding, and how it got there.
func _look_side(tint: Color) -> void:
	draw_rect(Rect2(8, 20, 144, 13), PANEL)
	draw_rect(Rect2(8, 33, 144, 1), tint)
	var asked: String = typed.to_upper() if typed != "" else view.get("title", "").to_upper()
	_write(asked.left(20) + ("-" if fmod(_clock, 1.0) < 0.5 else ""), Vector2(12, 23), INK)
	if trail.is_empty():
		_middle("WHAT IS...", 80, 60, DIM)
	for i in trail.size():
		var last := i == trail.size() - 1
		draw_rect(Rect2(12, 43 + i * 13, 4, 4), tint if last else DIM)
		if not last:
			draw_rect(Rect2(13, 47 + i * 13, 2, 9), DIM.darkened(0.4))
		_write(str(trail[i]).to_upper().left(21), Vector2(22, 42 + i * 13), INK if last else DIM)


## The word puzzle: your side of it.
func _play_side(tint: Color) -> void:
	if puzzle == null:
		return
	_board(puzzle.yours, puzzle.typing, Vector2(8, 19), 11)
	var x := 70.0
	if puzzle.is_done(puzzle.yours):
		_write("SOLVED!" if puzzle.is_won(puzzle.yours) else "IT WAS", Vector2(x, 24), tint)
		if not puzzle.is_won(puzzle.yours):
			_write(puzzle.word.to_upper(), Vector2(x, 36), INK)
	elif you_play:
		for i in 3:
			_write(["TYPE A WORD", "ENTER: TRY", "ESC: LEAVE"][i], Vector2(x, 22 + i * 11), INK if i == 0 else DIM)
		if your_word != "":
			for i in Words.split(your_word, 14).size():
				_write(Words.split(your_word, 14)[i], Vector2(x, 60 + i * 10), Computer.SIDES[0])
	else:
		_write("YOUR TURN", Vector2(x, 24), tint if fmod(_clock, 2.0) < 1.4 else DIM)
	# How the cat did, without giving anything away.
	if not you_play or puzzle.is_done(puzzle.yours):
		_write("CAT", Vector2(x, 54), DIM)
		for row in puzzle.its.size():
			var marks := WordPuzzle.marks(puzzle.its[row], puzzle.word)
			for i in WordPuzzle.LETTERS:
				draw_rect(Rect2(x + 26 + i * 5, 52 + row * 5, 4, 4), [PANEL, Computer.SIDES[3], Computer.SIDES[0]][marks[i]])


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


## What day it is, really, what the moon looks like, and what it does every day.
func _days_side(tint: Color) -> void:
	var now := Days.date()
	_middle(str(now.day), 30, 22, INK, 4)
	_middle(MONTHS[now.month - 1].left(3), 30, 55, tint)
	for i in 7:
		draw_rect(Rect2(8 + i * 7, 68, 5, 5), tint if i == now.weekday else PANEL)
	_moon(Vector2(30, 87), 8, Days.moon())
	if hobbies.is_empty():
		for i in 2:
			_write(["NO HABITS", "YET"][i], Vector2(74, 44 + i * 11), DIM)
	for i in hobbies.size():
		var h: Array = hobbies[i]
		var y := 21.0 + i * 19.0
		draw_rect(Rect2(66, y + 1, 5, 5), tint if h[2] else PANEL)
		_write(str(h[0]).to_upper().left(13), Vector2(74, y), INK if h[2] else DIM)
		for k in mini(int(h[1]), 13):
			draw_rect(Rect2(74 + k * 6, y + 9, 4, 3), tint.darkened(0.25))


## The moon as it is tonight. at: 0 new, 0.5 full.
func _moon(middle: Vector2, r: int, at: float) -> void:
	for y in range(-r, r + 1):
		var half := sqrt(maxf(r * r - y * y, 0.0))
		for x in range(-int(half), int(half) + 1):
			var edge := cos(at * TAU) * half
			var lit := float(x) > edge if at < 0.5 else float(x) < -edge
			draw_rect(Rect2(middle + Vector2(x, y), Vector2.ONE), Color("e6dcb0") if lit else PANEL)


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
