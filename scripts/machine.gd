class_name Machine
extends RefCounted
## Machines the raccoon builds. He doesn't have a list of them. He has learned from pages that every machine is three answers, and he
## puts them together as he likes (see monument.gd, form "machine", for how it's planned, built and saved like his other big works):
##   what pushes it     wind, water, a motor, or somebody's weight
##   how that gets on   cog wheels (slow and strong), a belt (over there), a crank (round becomes back and forth)
##   what it does       carries you round, lifts you, throws you up, swings you, or rings bells
##
## What moves here moves by the rules it would have: a long swing is slower than a short one, a small wheel turns faster than the big one it
## turns, and what throws you throws you exactly as high as he worked out. The same numbers move the picture and whoever stands on it (see
## Machines), and the same three answers are how everybody explains it.

const DOES := ["turns", "lifts", "throws", "swings", "rings"]
const POWERS := ["wind", "water", "motor", "weight"]
const VIAS := ["gears", "belt", "crank"]
const PULL := 9.81
## What a page has to speak of.
const WORDS := {
	"does": {"turns": "carousels?|carrousels?|merry-go-rounds?|turntables?|rotat(?:es?|ing) platforms?|revolving|roundabouts?|teacups?", "lifts": "elevators?|lifts?|hoists?|cranes?|jacks?|pistons?|hydraulic|raises?|lifting", "throws": "trampolines?|catapults?|trebuchets?|springboards?|ejection|launch(?:es|ed|er|ing)?|springs?|bounc\\w+",
		"swings": "swings?|pendulums?|swinging|pirate ships?|oscillat\\w+|metronomes?", "rings": "bells?|carillons?|chimes?|music(?:al)? box(?:es)?|barrel organs?|gongs?|glockenspiel"},
	"power": {"wind": "wind|windmills?|sails?|breeze|turbines?", "water": "water ?wheels?|water ?mills?|water-powered|streams?|rivers?|hydropower|tides?", "motor": "motors?|engines?|electric\\w*|steam|diesel|battery", "weight": "counterweights?|gravity|weights?|falling|pulleys?|treadles?"},
	"via": {"gears": "gears?|cogs?|cogwheels?|gear train|clockwork|teeth|pinions?", "belt": "belts?|chains?|ropes?|cables?|pulleys?", "crank": "cranks?|crankshafts?|cams?|camshaft|connecting rods?|levers?|linkages?|treadles?"},
}
## What makes a page one about machines.
const ABOUT := "windmills?|water ?wheels?|water ?mills?|carousels?|merry-go-rounds?|turntables?|elevators?|catapults?|trebuchets?|trampolines?|pendulums?|clockwork|automat(?:on|a)|machines?|mechanisms?|music(?:al)? box(?:es)?|carillons?|cranes?|amusement rides?|gears?|pulleys?|engines?|ferris wheels?|roller ?coasters?|contraptions?"
const ORDERS := "carousels?|merry-?go-?rounds?|turntables?|trampolines?|(?:launch|jump|bounce|bouncy) ?pads?|springboards?|catapults?|(?:giant |big )?swings?|swing ?sets?|pendulums?|music machines?|bell machines?|(?:wind|water)[ -]?(?:powered )?machines?|lifting platforms?|(?<!pinball |arcade |candy |bubble |espresso |ticket |sandwich |karaoke |washing |sewing |vending |slot |coffee |time |fax |answering |ice )machines?|contraptions?"


static func is_order(building: String) -> bool:
	return YourWords._has("^(?:%s)$" % ORDERS, building) != null


## What the words say about it: any of {"does", "power", "via"}.
static func asked(words: String) -> Dictionary:
	var out := {}
	for row: Array in [["does", "turns", "carousel|merry|turntable|spin|goes? (?:a)?round|turns?|rotat\\w+"], ["does", "lifts", "lifts?|lifting|goes? up|elevator|raises?"], ["does", "throws", "trampoline|pads?|springboard|catapult|throws?|launch\\w*|bounc\\w+|shoots? (?:me|us|you)"],
			["does", "swings", "swings?|swinging|pendulum"], ["does", "rings", "music|bells?|rings?|songs?|melod\\w+|sings?"], ["power", "wind", "wind\\w*|sails?"], ["power", "water", "water\\w*"], ["power", "motor", "motor|engine|electric\\w*|steam"], ["power", "weight", "weights?|gravity|when (?:i|you|we|somebody) steps?"],
			["via", "gears", "gears?|cogs?\\w*"], ["via", "belt", "belt|chain|rope"], ["via", "crank", "crank|lever"]]:
		if not out.has(row[0]) and YourWords._has("\\b(?:%s)\\b" % row[2], words):
			out[row[0]] = row[1]
	return out


## What a page teaches about one: only what it speaks of.
static func read(said: String) -> Dictionary:
	var out := {}
	for key: String in WORDS:
		var most := 1
		for value: String in WORDS[key]:
			var n := Pastime._match("(?i)\\b(?:%s)\\b" % WORDS[key][value]).search_all(said).size()
			if n > most:
				most = n
				out[key] = value
	return out


## All three answers. idea: what's given. known: other ones he read about, for what isn't.
static func made(work: Dictionary, idea: Dictionary, known: Array, rng: RandomNumberGenerator) -> void:
	var from := {}
	for key: String in ["does", "power", "via"]:
		var could: Array = {"does": DOES, "power": POWERS, "via": VIAS}[key]
		if could.has(idea.get(key)):
			work[key] = idea[key]
			continue
		var others := known.filter(func(k: Dictionary) -> bool: return could.has(k.get(key)))
		if not others.is_empty() and rng.randf() < 0.75: # this from here and that from there: nobody has that one yet
			var o: Dictionary = others[rng.randi() % others.size()]
			work[key] = o[key]
			from[o.get("name", "")] = true
		else:
			work[key] = could[rng.randi() % could.size()]
	if work.does == "swings" and not idea.has("via"):
		work.via = "crank"
	if work.does == "rings" and work.power == "weight" and not idea.has("power"):
		work.power = "wind"
	if not idea.has("tall"):
		work.tall = {"turns": rng.randf_range(4.0, 7.0), "lifts": rng.randf_range(6.5, 11.0), "throws": rng.randf_range(4.0, 8.0), "swings": rng.randf_range(5.0, 7.5), "rings": rng.randf_range(4.0, 6.0)}[work.does]
	fit(work)
	if work.does == "throws": # nobody lands on a statue
		work.erase("cubes")
		work.erase("colors")
		work.of = ""
	work.tune = range(12).map(func(i: int) -> int: return rng.randi() % 6 if i % 4 != 3 or rng.randf() < 0.4 else -1)
	work.from = from.keys().filter(func(n: String) -> bool: return n != "")


## No machine is higher than it works.
static func fit(work: Dictionary) -> void:
	work.tall = clampf(work.tall, {"turns": 3.0, "lifts": 5.0, "throws": 3.0, "swings": 4.2, "rings": 3.6}[work.does], {"turns": 9.0, "lifts": 15.0, "throws": 15.0, "swings": 8.0, "rings": 8.0}[work.does])


## Where something can stand on it that shows what it's for: [where, how high, how wide], or [].
static func perch(w: Dictionary) -> Array:
	var c := middle(w)
	match w.does:
		"lifts": return [Vector3(c.x, w.tall + 1.08, c.y), clampf(w.tall * 0.2, 1.0, 2.4), 1.0]
		"swings": return [Vector3(c.x, w.tall + 0.12, c.y), 1.0, 0.7]
		"rings": return [Vector3(c.x, w.tall + 0.66, c.y), 1.0, 0.7]
	return []


# --- Where everything is -------------------------------------------------------------------------

## Half as wide as the deck.
static func deck_of(w: Dictionary) -> float:
	return {"turns": clampf(1.7 + w.tall * 0.12, 2.1, 2.6), "lifts": 1.45, "throws": 1.2, "swings": 1.25, "rings": 1.5}[w.does]


## Where the deck is, and where the machine stands that moves it. From the middle, on the ground.
static func middle(w: Dictionary) -> Vector2:
	return Vector2(-0.65, 0.0)


static func drive_at(w: Dictionary) -> Vector2:
	return Vector2(middle(w).x + deck_of(w) + 1.05, 0.0)


static func foot(w: Dictionary) -> float:
	var r := deck_of(w)
	return maxf(r + (1.95 if w.power == "water" else 1.3), r + sway(w) + 0.15 if w.does == "swings" else 0.0)


static func long_of(w: Dictionary) -> float: # the ropes of the swing
	return w.tall - 0.5


static func sway(w: Dictionary) -> float: # metres to each side
	return minf(long_of(w) * 0.45, 2.6)


## How high it throws, in metres.
static func throws(w: Dictionary) -> float:
	return clampf(w.tall * 0.62, 1.8, 8.0)


## [Rect2, how high], from the middle. The first one only keeps the animals off, so nobody walks under it by accident.
static func bodies(w: Dictionary) -> Array:
	var f := foot(w)
	var d := drive_at(w)
	var out := [[Rect2(-f, -f, f * 2.0, f * 2.0), 0.0], [Rect2(d.x - 0.5, -0.65, 1.0, 1.3), 1.3]]
	for p: Vector2 in legs(w):
		out.append([Rect2(p, Vector2.ZERO).grow(0.13), 3.0])
	return out


static func legs(w: Dictionary) -> Array:
	var c := middle(w)
	var r := deck_of(w)
	match w.does:
		"lifts": return [c + Vector2(-r - 0.2, -r - 0.2), c + Vector2(r + 0.2, -r - 0.2), c + Vector2(-r - 0.2, r + 0.2), c + Vector2(r + 0.2, r + 0.2)]
		"swings": return [c + Vector2(-r - 0.35, -1.1), c + Vector2(-r - 0.35, 1.1), c + Vector2(r + 0.35, -1.1), c + Vector2(r + 0.35, 1.1)]
		"rings": return [c + Vector2(-r - 0.1, 0), c + Vector2(r + 0.1, 0)]
	return []


# --- What moves ------------------------------------------------------------------------------------

## Everything that moves: [{"at": what it turns around, "how", "rate", "rows": blocks from there, "deck": {"round", "r", "top"} if one can stand on it}].
static func parts(w: Dictionary, colors: Array, base: Color, rng: RandomNumberGenerator) -> Array:
	var out := []
	var c := middle(w)
	var r := deck_of(w)
	var d := drive_at(w)
	match w.does:
		"turns":
			var rows := []
			for i in 6: # a round floor out of straight pieces
				var a := PI * i / 6.0
				_row(rows, Vector3(0, -0.07 - 0.002 * i, 0), Vector3(r * 2.0, 0.14, r * 0.535), colors[2] if i % 2 == 0 else colors[0], 0.86, 0.0, Basis(Vector3.UP, a))
			_row(rows, Vector3(0, 0.02, 0), Vector3(r * 0.7, 0.1, r * 0.7), colors[1], 0.95)
			for i in 6:
				var a := TAU * i / 6.0 + 0.26
				var p := Vector3(cos(a), 0, sin(a)) * (r - 0.16)
				_row(rows, p + Vector3(0, 0.5, 0), Vector3(0.1, 1.0, 0.1), colors[1], 0.92)
				_row(rows, p + Vector3(0, 1.05, 0), Vector3.ONE * 0.2, Blueprint.GLOW, 1.0, 0.9)
			if w.has("cubes"): # what it's for stands in the middle and looks at everybody once
				Monument._figure(rows, w, Vector3(0, 0.07, 0), clampf(w.tall * 0.42, 1.2, 3.4), r * 0.42, base, rng, 0, 300)
			else:
				for k in 5:
					_row(rows, Vector3(0, 0.3 + k * 0.42, 0), Vector3(0.5 - k * 0.07, 0.42, 0.5 - k * 0.07), colors[3] if k % 2 == 0 else colors[1], 0.9, 0.0, Basis(Vector3.UP, k * 0.4))
				_row(rows, Vector3(0, 2.45, 0), Vector3.ONE * 0.34, Blueprint.GLOW, 1.0, 1.0)
			out.append({"at": Vector3(c.x, 0.42, c.y), "how": "spin", "axis": Vector3.UP, "rate": 1.5 / r, "rows": rows, "deck": {"round": true, "r": r, "top": 0.0}})
		"lifts":
			var rows := []
			_row(rows, Vector3(0, -0.09, 0), Vector3(r * 2.0, 0.18, r * 2.0), colors[2], 0.8)
			_row(rows, Vector3(0, -0.0, 0), Vector3(r * 1.5, 0.03, r * 1.5), colors[0], 0.95)
			for s: float in [-1.0, 1.0]:
				_row(rows, Vector3(s * (r - 0.08), 0.85, 0), Vector3(0.09, 0.09, r * 2.0), colors[1], 0.95)
				for z: float in [-1.0, 0.0, 1.0]:
					_row(rows, Vector3(s * (r - 0.08), 0.42, z * (r - 0.08)), Vector3(0.09, 0.84, 0.09), colors[1], 0.88)
				_row(rows, Vector3(s * (r - 0.2), 1.02, s * (r - 0.2)), Vector3.ONE * 0.22, Blueprint.GLOW, 1.0, 0.9)
			out.append({"at": Vector3(c.x, 0.3, c.y), "how": "rise", "high": w.tall - 2.6, "rows": rows, "deck": {"round": false, "r": r, "top": 0.015}})
			var wheel := []
			_wheel(wheel, 0.5, 0.14, 12, colors[3], colors[1])
			out.append({"at": Vector3(c.x, w.tall - 0.1, c.y - r - 0.3), "how": "wind", "axis": Vector3(0, 0, 1), "rate": 2.0, "rows": wheel})
		"throws":
			var rows := []
			_row(rows, Vector3(0, -0.06, 0), Vector3(r * 2.0, 0.12, r * 2.0), colors[3], 0.86)
			for i in 4: # which way it goes
				_row(rows, Vector3(0, 0.005, 0) + Basis(Vector3.UP, i * PI * 0.5) * Vector3(r * 0.42, 0, r * 0.42), Vector3(0.7, 0.03, 0.16), Blueprint.GLOW, 1.0, 0.6, Basis(Vector3.UP, i * PI * 0.5 + PI * 0.25))
			out.append({"at": Vector3(c.x, 0.5, c.y), "how": "spring", "rows": rows, "deck": {"round": false, "r": r, "top": 0.02}})
			for i in 4: # the spring under it gets shorter ring by ring
				var ring := []
				for k in 4:
					_row(ring, Basis(Vector3.UP, k * PI * 0.5) * Vector3(0, 0, 0.6), Vector3(1.28, 0.07, 0.1), colors[1], 0.9 - 0.05 * (i % 2), 0.0, Basis(Vector3.UP, k * PI * 0.5))
				out.append({"at": Vector3(c.x, 0.12 + i * 0.09, c.y), "how": "coil", "part": (i + 0.5) / 4.0, "rows": ring})
		"swings":
			var long := long_of(w)
			var rows := []
			_row(rows, Vector3(0, -long - 0.08, 0), Vector3(r * 2.0, 0.16, r * 1.7), colors[2], 0.84)
			for s: float in [-1.0, 1.0]:
				_row(rows, Vector3(0, -long + 0.42, s * r * 0.82), Vector3(r * 2.0, 0.09, 0.09), colors[1], 0.95)
				for z: float in [-1.0, 1.0]:
					_row(rows, Vector3(s * (r - 0.05), -long * 0.5, z * r * 0.4), Vector3(0.07, long, 0.07), colors[1], 0.8, 0.0, Basis(Vector3(1, 0, 0), z * atan2(r * 0.8, long)))
			out.append({"at": Vector3(c.x, w.tall, c.y), "how": "swing", "rows": rows, "deck": {"round": false, "r": r, "long": r * 0.85, "top": -long}})
		"rings":
			var n := 6
			for i in n: # the big ones are low, the small ones are high
				var big := lerpf(0.62, 0.28, i / float(n - 1))
				var rows := []
				_row(rows, Vector3(0, -0.14, 0), Vector3(0.05, 0.28, 0.05), colors[1], 0.7)
				for k in 4:
					var wide: float = big * [0.55, 0.72, 0.84, 1.1][k]
					_row(rows, Vector3(0, -0.28 - big * (k + 0.5) * 0.27, 0), Vector3(wide, big * 0.275, wide), Color("d9b04a").lerp(base, 0.35), 0.86 - 0.04 * k, 0.05)
				_row(rows, Vector3(0, -0.34 - big * 1.15, 0), Vector3.ONE * big * 0.26, colors[1], 0.7)
				out.append({"at": Vector3(c.x + lerpf(-1.0, 1.0, i / float(n - 1)) * (r - 0.3), w.tall - 0.3, c.y), "how": "bell", "bell": i, "rows": rows})
			var drum := []
			for k in 4:
				_row(drum, Vector3.ZERO, Vector3(r * 1.7, 0.62, 0.26), base if k % 2 == 0 else colors[2], 0.8, 0.0, Basis(Vector3(1, 0, 0), k * PI * 0.25))
			for i in w.tune.size():
				if w.tune[i] >= 0: # the tune is in the pins. One can read it with a paw
					var a: float = TAU * i / w.tune.size()
					_row(drum, Vector3(lerpf(-1.0, 1.0, w.tune[i] / 5.0) * (r * 0.8), sin(a) * 0.36, cos(a) * 0.36), Vector3(0.09, 0.14, 0.09), Blueprint.GLOW, 1.0, 0.7, Basis(Vector3(1, 0, 0), -a))
			out.append({"at": Vector3(c.x, 1.3, c.y), "how": "spin", "axis": Vector3(-1, 0, 0), "rate": TAU / (w.tune.size() * BEAT), "rows": drum})
	# What pushes.
	var turn := 1.0
	match w.power:
		"wind":
			var rows := []
			var long := sail(w)
			for i in 4:
				var b := Basis(Vector3(0, 0, 1), i * PI * 0.5)
				_row(rows, b * Vector3(0, long * 0.5, 0), Vector3(0.1, long, 0.1), colors[1], 0.7, 0.0, b)
				_row(rows, b * Vector3(0.27, long * 0.58, 0.02), Vector3(0.46, long * 0.8, 0.05), colors[0].lerp(Color("e8e2d4"), 0.6), 0.96, 0.0, b)
				_row(rows, b * Vector3(0.27, long * 0.58, 0.05), Vector3(0.46, 0.05, 0.05), colors[1], 0.7, 0.0, b)
			_row(rows, Vector3(0, 0, 0.1), Vector3(0.34, 0.34, 0.2), colors[3], 0.95)
			out.append({"at": Vector3(d.x + 0.62, mast(w), 0), "how": "spin", "faces": OUT, "axis": Vector3(0, 0, -1), "rate": 0.95, "rows": rows, "gusts": true})
		"water":
			var rows := []
			for i in 8:
				var b := Basis(Vector3(0, 0, 1), i * PI * 0.25)
				_row(rows, b * Vector3(0, 0.5, 0), Vector3(0.08, 1.0, 0.1), colors[1], 0.75, 0.0, b)
				_row(rows, b * Vector3(0, 1.0, 0), Vector3(0.12, 0.34, 0.6), base, 0.85, 0.0, b)
				_row(rows, b * Vector3(0.36, 0.86, 0), Vector3(0.7, 0.09, 0.5), base.darkened(0.12), 0.8, 0.0, b * Basis(Vector3(0, 0, 1), -PI * 0.125))
			out.append({"at": Vector3(d.x + 1.05, 1.28, 0), "how": "spin", "faces": OUT, "axis": Vector3(0, 0, -1), "rate": 0.8, "rows": rows})
		"weight":
			var rows := []
			_row(rows, Vector3.ZERO, Vector3(0.62, 0.72, 0.5), base.darkened(0.2), 0.7)
			_row(rows, Vector3(0, 0.46, 0), Vector3(0.2, 0.2, 0.2), colors[1], 0.9)
			_row(rows, Vector3(0, 0, 0.26), Vector3(0.26, 0.26, 0.04), colors[3], 1.0, 0.3)
			out.append({"at": Vector3(d.x + 0.12, 0.45, 1.0), "how": "sink", "high": 2.3, "rows": rows})
			turn = 1.0
		"motor": turn = 2.2
	# How it gets over there.
	var small := []
	var big := []
	_wheel(small, 0.24, 0.12, 6, colors[3], colors[1])
	_wheel(big, 0.5, 0.12, 12, colors[1], colors[3])
	var side := -0.74
	match w.via:
		"gears":
			out.append({"at": Vector3(d.x + 0.27, 1.0, side), "how": "spin", "axis": Vector3(0, 0, 1), "rate": turn * 1.6, "rows": small})
			out.append({"at": Vector3(d.x - 0.36, 0.62, side), "how": "spin", "axis": Vector3(0, 0, 1), "rate": -turn * 0.8, "rows": big})
		"belt":
			out.append({"at": Vector3(d.x + 0.3, 1.0, side), "how": "spin", "axis": Vector3(0, 0, 1), "rate": turn * 1.6, "rows": small})
			out.append({"at": Vector3(d.x - 0.75, 0.5, side), "how": "spin", "axis": Vector3(0, 0, 1), "rate": turn * 1.6, "rows": small.duplicate(true)})
		"crank":
			_row(big, Vector3(0.36, 0, -0.1), Vector3(0.14, 0.14, 0.2), Blueprint.GLOW, 1.0, 0.7)
			out.append({"at": Vector3(d.x + 0.1, 0.85, side), "how": "spin", "axis": Vector3(0, 0, 1), "rate": turn, "rows": big})
			var rod := []
			_row(rod, Vector3(-ROD * 0.5, 0, 0), Vector3(ROD, 0.12, 0.08), colors[3], 0.9)
			_row(rod, Vector3(-ROD, 0, 0), Vector3(0.2, 0.2, 0.12), colors[1], 0.9)
			out.append({"at": Vector3(d.x + 0.1, 0.85, side - 0.2), "how": "rod", "rate": turn, "arm": 0.36, "rows": rod})
	return out


const OUT := Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)) # wheels in the open look away from the deck
const ROD := 0.8
const BEAT := 0.42             # seconds from one pin to the next

static func sail(w: Dictionary) -> float:
	return clampf(w.tall * 0.34, 1.3, 2.6)


static func mast(w: Dictionary) -> float:
	return maxf(1.7 + sail(w), w.tall * 0.8)


static func _row(out: Array, at: Vector3, size: Vector3, color: Color, shade := 0.8, lamp := 0.0, turned_as := Basis.IDENTITY) -> void:
	out.append([6, at, size, color, shade, lamp, 0.0, 0.0, 0, turned_as])


static func _wheel(out: Array, radius: float, thick: float, teeth: int, color: Color, hub: Color) -> void:
	for i in teeth / 2:
		_row(out, Vector3.ZERO, Vector3(radius * 2.0 + 0.08, radius * 0.34, thick), color, 0.8 + 0.06 * (i % 2), 0.0, Basis(Vector3(0, 0, 1), PI * i / (teeth / 2)))
	_row(out, Vector3(0, 0, -thick * 0.6), Vector3(radius * 0.6, radius * 0.6, thick * 0.6), hub, 0.95)


## Where a part is. t: how far the machine has run, in seconds. now: {"press": how far the spring is down, 0 to 1, "swing": how much it swings, "rang": seconds since each bell, "wind"}.
static func pose(p: Dictionary, w: Dictionary, t: float, now: Dictionary) -> Transform3D:
	var at: Vector3 = p.at
	match p.how:
		"spin": return Transform3D(p.get("faces", Basis.IDENTITY) * Basis(p.axis, fposmod(t * p.rate, TAU)), at)
		"rise": return Transform3D(Basis.IDENTITY, at + Vector3(0, risen(w, t) * p.high, 0))
		"wind": return Transform3D(Basis(p.axis, risen(w, t) * p.rate * TAU), at)
		"spring": return Transform3D(Basis.IDENTITY, at - Vector3(0, 0.34 * now.get("press", 0.0), 0))
		"coil": return Transform3D(Basis.IDENTITY, at - Vector3(0, 0.34 * p.part * now.get("press", 0.0), 0))
		"swing": return Transform3D(Basis(Vector3(1, 0, 0), leaned(w, t) * now.get("swing", 1.0)), at)
		"bell":
			var rang: Array = now.get("rang", [])
			var s: float = rang[p.bell] if p.bell < rang.size() else 9.0
			return Transform3D(Basis(Vector3(1, 0, 0), 0.5 * exp(-1.6 * s) * sin(8.0 * s)), at)
		"sink":
			var u := fposmod(t * 0.09, 1.0)
			return Transform3D(Basis.IDENTITY, at + Vector3(0, p.high * (1.0 - u / 0.85 if u < 0.85 else (u - 0.85) / 0.15), 0))
		"rod":
			var a: float = t * p.rate
			var pin := Vector3(cos(a), sin(a), 0) * float(p.arm)
			return Transform3D(Basis(Vector3(0, 0, 1), sin(a) * p.arm / ROD), at + pin) # its other end stays level
	return Transform3D(Basis.IDENTITY, at)


## 0 at the bottom, 1 at the top. It waits at both ends, so somebody can get on.
static func risen(w: Dictionary, t: float) -> float:
	var go: float = maxf((w.tall - 2.6) / 1.5, 2.0)
	var u := fposmod(t, go * 2.0 + WAITS * 2.0)
	if u < WAITS:
		return 0.0
	if u < WAITS + go:
		return smoothstep(0.0, 1.0, (u - WAITS) / go)
	if u < WAITS * 2.0 + go:
		return 1.0
	return smoothstep(1.0, 0.0, (u - WAITS * 2.0 - go) / go)


const WAITS := 4.5

## A long one is slow and a short one is quick. That's not a setting.
static func leaned(w: Dictionary, t: float) -> float:
	return sway(w) / long_of(w) * sin(t * sqrt(PULL / long_of(w)))


# --- What stands still ------------------------------------------------------------------------------

static func blocks(w: Dictionary, colors: Array, base: Color, part: Callable) -> void:
	var c := middle(w)
	var r := deck_of(w)
	var d := drive_at(w)
	match w.does:
		"turns":
			for i in 4:
				part.call(Vector3(c.x, 0.09 + 0.002 * i, c.y), Vector3(r * 1.5, 0.18, r * 1.5), base.darkened(0.25), 0.55, 0.0, 0, i * PI * 0.125 + 0.07)
			part.call(Vector3(c.x, 0.24, c.y), Vector3(0.7, 0.2, 0.7), colors[1], 0.7, 0.0, 1)
		"lifts":
			part.call(Vector3(c.x, 0.06, c.y), Vector3(r * 2.2, 0.1, r * 2.2), base.darkened(0.25), 0.55, 0.0, 0)
			for p: Vector2 in legs(w):
				var n := maxi(roundi(w.tall / 1.5), 3)
				for i in n:
					part.call(Vector3(p.x, w.tall * (i + 0.5) / n, p.y), Vector3(0.24, w.tall / n - 0.02, 0.24), colors[1], 0.72 + 0.08 * (i % 2), 0.0, 1)
			for i in range(1, maxi(roundi(w.tall / 2.6), 2)): # it would lean without these
				var y: float = w.tall * i / maxi(roundi(w.tall / 2.6), 2)
				for s: float in [-1.0, 1.0]:
					part.call(Vector3(c.x - r - 0.2, y, c.y), Vector3(0.12, 0.12, r * 2.0 + 0.4), base, 0.8, 0.0, 2)
					part.call(Vector3(c.x, y, c.y - r - 0.2), Vector3(r * 2.0 + 0.4, 0.12, 0.12), base, 0.8, 0.0, 2)
			for s: float in [-1.0, 1.0]:
				part.call(Vector3(c.x + s * (r + 0.2), w.tall, c.y), Vector3(0.3, 0.26, r * 2.0 + 0.7), colors[1], 0.92, 0.0, 3)
				part.call(Vector3(c.x, w.tall, c.y + s * (r + 0.2)), Vector3(r * 2.0 + 0.7, 0.26, 0.3), colors[1], 0.92, 0.0, 3)
			for i in 4: # a small roof, so nobody up there gets rained on
				part.call(Vector3(c.x, w.tall + 0.24 + i * 0.24, c.y), Vector3(r * 2.3 - i * 0.72, 0.25, r * 2.3 - i * 0.72), colors[2], 0.66 + 0.06 * i, 0.0, 5)
		"throws":
			part.call(Vector3(c.x, 0.06, c.y), Vector3(r * 2.3, 0.1, r * 2.3), base.darkened(0.2), 0.6, 0.0, 0)
			for s: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				part.call(Vector3(c.x + s.x * (r + 0.02), 0.3, c.y + s.y * (r + 0.02)), Vector3(0.22, 0.5, 0.22), colors[1], 0.85, 0.0, 1)
		"swings":
			for s: float in [-1.0, 1.0]:
				for z: float in [-1.0, 1.0]: # two legs that lean on each other
					var n := maxi(roundi(w.tall / 0.5), 6)
					for i in n:
						var u := (i + 0.5) / n
						part.call(Vector3(c.x + s * (r + 0.35), w.tall * u, c.y + z * 1.1 * (1.0 - u)), Vector3(0.24, w.tall / n + 0.01, 0.26), colors[1], 0.74 + 0.06 * (i % 2), 0.0, 1)
				part.call(Vector3(c.x + s * (r + 0.35), w.tall * 0.42, c.y), Vector3(0.14, 0.14, 1.3), base, 0.85, 0.0, 2)
				part.call(Vector3(c.x + s * (r + 0.35), w.tall + 0.24, c.y), Vector3.ONE * 0.3, Blueprint.GLOW, 1.0, 0.9, 6)
			part.call(Vector3(c.x, w.tall, c.y), Vector3(r * 2.0 + 1.0, 0.24, 0.24), colors[3], 0.9, 0.0, 3)
		"rings":
			part.call(Vector3(c.x, 0.1, c.y), Vector3(r * 2.4, 0.2, 1.3), base.darkened(0.2), 0.6, 0.0, 0)
			for p: Vector2 in legs(w):
				var n := maxi(roundi(w.tall / 0.8), 3)
				for i in n:
					part.call(Vector3(p.x, w.tall * (i + 0.5) / n, p.y), Vector3(0.26, w.tall / n - 0.02, 0.36), colors[1], 0.72 + 0.08 * (i % 2), 0.0, 1)
			part.call(Vector3(c.x, w.tall - 0.18, c.y), Vector3(r * 2.0 + 0.7, 0.24, 0.3), colors[3], 0.9, 0.0, 3)
			for i in 3:
				part.call(Vector3(c.x, w.tall + 0.06 + i * 0.24, c.y), Vector3(r * 2.0 + 1.0 - i * 0.3, 0.25, 1.3 - i * 0.4), colors[2], 0.68 + 0.06 * i, 0.0, 5)
			part.call(Vector3(c.x + r * 0.95, 1.3, c.y), Vector3(0.3, 0.14, 0.14), colors[1], 0.8, 0.0, 3)
			part.call(Vector3(c.x - r * 0.95, 1.3, c.y), Vector3(0.3, 0.14, 0.14), colors[1], 0.8, 0.0, 3)
	# The house of whatever pushes.
	part.call(Vector3(d.x, 0.12, 0), Vector3(1.24, 0.24, 1.5), base.darkened(0.25), 0.6, 0.0, 0)
	for i in 3:
		part.call(Vector3(d.x, 0.42 + i * 0.34, 0), Vector3(0.96, 0.33, 1.24), colors[0], 0.68 + 0.07 * (i % 2), 0.0, 2)
	part.call(Vector3(d.x, 1.34, 0), Vector3(1.14, 0.12, 1.42), colors[1], 0.95, 0.0, 3)
	part.call(Vector3((c.x + r + d.x) * 0.5 - 0.1, 0.2, 0), Vector3(maxf(d.x - c.x - r, 0.4) + 0.2, 0.14, 0.3), base.darkened(0.1), 0.7, 0.0, 3) # the shaft
	if w.via == "belt":
		for y: float in [0.26, -0.25]:
			part.call(Vector3(d.x - 0.22, 0.75 + y, -0.74), Vector3(1.12, 0.05, 0.1), base.darkened(0.4), 0.6, 0.0, 5)
	match w.power:
		"wind":
			var high := mast(w)
			var n := maxi(roundi((high - 1.4) / 0.55), 2)
			for i in n:
				var u := (i + 0.5) / n
				part.call(Vector3(d.x, 1.4 + (high - 1.4) * u, 0), Vector3(lerpf(0.86, 0.5, u), (high - 1.4) / n + 0.01, lerpf(0.9, 0.56, u)), colors[0], 0.7 + 0.07 * (i % 2), 0.0, 3)
			part.call(Vector3(d.x + 0.06, high + 0.04, 0), Vector3(0.96, 0.5, 0.7), colors[1], 0.88, 0.0, 5)
			for i in 3:
				part.call(Vector3(d.x, high + 0.38 + i * 0.2, 0), Vector3(0.9 - i * 0.26, 0.21, 0.96 - i * 0.26), colors[2], 0.7 + 0.06 * i, 0.0, 5)
			part.call(Vector3(d.x, 1.85, 0.44), Vector3(0.24, 0.34, 0.1), Blueprint.GLOW, 1.0, 0.8, 6)
		"water":
			var water := Color.from_ok_hsl(0.56, 0.5, 0.55)
			var put := func(p: Vector3, size: Vector3, color: Color, shade: float, lamp: float, stage: int) -> void: # over there, turned like the wheel
				part.call(Vector3(d.x + p.z, p.y, -p.x), Vector3(size.z, size.y, size.x), color, shade, lamp, stage)
			put.call(Vector3(0, 0.1, 1.05), Vector3(2.5, 0.2, 1.0), base.darkened(0.15), 0.6, 0.0, 0)
			put.call(Vector3(0, 0.21, 1.05), Vector3(2.3, 0.04, 0.8), water, 0.95, 0.12, 5)
			put.call(Vector3(0.45, 1.98, 0.3), Vector3(0.24, 1.2, 0.24), colors[1], 0.8, 0.0, 3)
			put.call(Vector3(0.5, 2.62, 0.75), Vector3(0.66, 0.1, 1.3), colors[1], 0.85, 0.0, 3)
			put.call(Vector3(0.5, 2.69, 0.75), Vector3(0.46, 0.06, 1.26), water, 1.0, 0.15, 5)
			for i in 5:
				put.call(Vector3(0.98, 2.5 - i * 0.46, 1.05), Vector3(0.1, 0.44, 0.44), water.lightened(0.1 * (i % 2)), 1.0, 0.18, 6)
		"motor":
			part.call(Vector3(d.x + 0.2, 1.75, 0.3), Vector3(0.26, 0.72, 0.26), base, 0.75, 0.0, 5)
			part.call(Vector3(d.x + 0.2, 2.14, 0.3), Vector3(0.36, 0.1, 0.36), colors[1], 0.95, 0.0, 5)
			part.call(Vector3(d.x - 0.2, 1.52, -0.2), Vector3(0.3, 0.26, 0.3), Blueprint.GLOW, 1.0, 1.0, 6)
			for i in 3:
				part.call(Vector3(d.x + 0.49, 0.5 + i * 0.24, 0), Vector3(0.06, 0.1, 0.8), colors[1], 0.6, 0.0, 6)
		"weight":
			for s: float in [-1.0, 1.0]:
				part.call(Vector3(d.x + 0.12 + s * 0.5, 1.9, 1.0), Vector3(0.16, 3.8, 0.2), colors[1], 0.78, 0.0, 3)
			part.call(Vector3(d.x + 0.12, 3.76, 1.0), Vector3(1.3, 0.2, 0.36), colors[3], 0.9, 0.0, 3)
			part.call(Vector3(d.x, 3.76, 0.45), Vector3(0.16, 0.16, 1.2), colors[1], 0.8, 0.0, 3)
			part.call(Vector3(d.x, 2.5, 0.0), Vector3(0.1, 2.4, 0.1), colors[1], 0.7, 0.0, 3)


# --- Words -----------------------------------------------------------------------------------------

static func called(w: Dictionary) -> String:
	var it: String = {"turns": "roundabout", "lifts": "lift", "throws": "thrower", "swings": "swing", "rings": "bell machine"}[w.does]
	if w.does == "turns" and w.get("of", "") != "":
		return "the %s roundabout" % w.of
	return "the %s %s" % [{"wind": "wind", "water": "water", "motor": "motor", "weight": "stone"}[w.power], it]


static func told(w: Dictionary) -> String:
	return "a machine. %s, and %s" % [{"wind": "The wind pushes", "water": "Water pushes", "motor": "A motor pushes", "weight": "Whoever steps on it pushes"}[w.power],
		{"turns": "a floor goes round%s" % (" with %s in the middle" % Feelings.a(w.of) if w.get("of", "") != "" else ""), "lifts": "a floor goes up, %d steps, and comes back" % roundi((w.tall - 2.6) / 0.7), "throws": "it throws you as high as %d steps" % roundi(throws(w) / 0.7), "swings": "a whole floor swings", "rings": "six bells play what he told them"}[w.does]]


## How it works, step by step. That's the whole secret of it.
static func how(w: Dictionary, cat := false) -> String:
	if cat:
		return "%s %s" % [{"wind": "the wind can't keep its paws off the sails.", "water": "water falls on a wheel, and the wheel doesn't like it and turns away.", "motor": "there's something in the little house that wants to turn.", "weight": "you're heavy, so a stone has to come down."}[w.power],
			{"turns": "then the floor goes round and the city goes past.", "lifts": "then the floor goes up, waits, and comes back for you.", "throws": "then the floor doesn't want you any more. up you go.", "swings": "then everything goes there and back.", "rings": "then the pins tell the bells when."}[w.does]]
	return "%s %s %s" % [{"wind": "wind on the sails.", "water": "water falls on the wheel, and it's heavy, so the wheel turns.", "motor": "a motor.", "weight": "you step on it, and a stone comes down."}[w.power],
		{"gears": "small wheel turns the big wheel: slower, but stronger.", "belt": "a belt brings the turning over there.", "crank": "a crank makes back and forth out of round."}[w.via],
		{"turns": "and the floor goes round.", "lifts": "and it winds the floor up.", "throws": "that presses the spring. then the spring lets go.", "swings": "just a push at the right moment. a long swing is slow, a short one is quick.", "rings": "pins on a drum, and each one pulls a bell."}[w.does]]


static func use(w: Dictionary) -> String:
	return {"turns": "step on and hold on to nothing. further out is faster.", "lifts": "wait until it's down, step on, stand still. it waits at the top, too.", "throws": "stand in the middle. then wait. not long.", "swings": "hop on when it's in the middle. it comes by all the time.", "rings": "you don't have to do anything. just listen."}[w.does]


static func is_sound(w: Dictionary) -> bool:
	return DOES.has(w.get("does")) and POWERS.has(w.get("power")) and VIAS.has(w.get("via")) and w.get("tune") is Array and w.tune.size() == 12 and w.tune.all(func(v: Variant) -> bool: return (v is float or v is int) and v >= -1 and v < 6) and (w.get("from", []) is Array) and w.get("from", []).all(func(v: Variant) -> bool: return v is String)
