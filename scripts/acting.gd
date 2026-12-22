class_name Acting
extends RefCounted
## How the cat pretends to be things. Each act is a few numbers, so that later its AI can
## make up acts for anything it reads about.
##
## speed: walking, turn: circling, weave: side to side, bob: up and down in metres,
## roll and lean: tilting in radians, low: crouching, rate: how fast all that repeats,
## paw: holds one up, stare: looks straight at you.

const ACTS := {
	"fish": {"speed": 0.9, "turn": 0.5, "weave": 1.3, "roll": 0.1, "bob": 0.05, "rate": 3.2},
	"whale": {"speed": 0.8, "turn": 0.35, "bob": 0.34, "lean": 0.24, "rate": 1.1},
	"snail": {"speed": 0.16, "low": 0.2, "rate": 1.0, "lean": 0.03},
	"boat": {"speed": 0.5, "turn": 0.25, "roll": 0.16, "bob": 0.07, "lean": 0.07, "rate": 1.5},
	"moon": {"speed": 0.7, "turn": 0.55, "bob": 0.28, "rate": 0.5},
	"lighthouse": {"turn": 0.9, "rate": 1.0},
	"tree": {"roll": 0.09, "rate": 0.9},
	"cactus": {"paw": 1.0, "rate": 1.0},
	"mushroom": {"low": 0.26, "grow": true, "rate": 0.7},
	"teapot": {"roll": 0.34, "pour": true, "paw": 0.6, "rate": 0.8},
	"owl": {"stare": true, "low": 0.1, "turn": 0.25, "rate": 0.5},
	"eye": {"stare": true, "rate": 1.0},
	"arch": {"lean": 0.2, "low": 0.08, "rate": 0.6},
	"stairs to nowhere": {"speed": 0.4, "bob": 0.3, "steps": true, "rate": 4.0},
}


## Body position at a moment: x lift, y roll, z lean, w crouch.
static func pose(act: Dictionary, time: float) -> Vector4:
	if act.has("moves"): # what it saw, with its own body
		var at := Moves.at(act.moves, time)
		return Vector4(maxf(at.y, 0.0) * 0.55, -at.x * 0.34, 0.0, maxf(-at.y, 0.0) * 0.45)
	var beat: float = time * act.get("rate", 1.0)
	var wave := sin(beat)
	var lift: float = act.get("bob", 0.0) * (absf(wave) if act.get("steps", false) else 0.5 + wave * 0.5)
	var roll := maxf(wave, 0.0) if act.get("pour", false) else wave
	var low := 0.5 - 0.5 * wave if act.get("grow", false) else 1.0
	if act.has("hops"):
		lift += act.hops * maxf(wave, 0.0)
		low = maxf(-wave, 0.0) # gathers itself between hops
	if act.has("burst"):
		var at := fposmod(beat / TAU, 1.0)
		low = smoothstep(0.0, 0.62, at) if at < 0.62 else 0.0
		if at >= 0.62:
			lift += act.burst * sin((at - 0.62) / 0.38 * PI)
	var shake: float = act.get("shake", 0.0) * sin(time * 38.0) * (low if act.has("burst") else 1.0)
	return Vector4(lift, act.get("roll", 0.0) * roll + shake,
			act.get("lean", 0.0) * cos(beat), act.get("low", 0.0) * low)


## How high it holds its paw. Digging takes turns.
static func paw(act: Dictionary, time: float) -> float:
	if act.get("scratch", false):
		return 0.5 + 0.5 * sin(time * act.get("rate", 1.0))
	return act.get("paw", 0.0)


# --- Anything else -------------------------------------------------------------------------
# What a thing does, in a word or two, is enough to move like it.

## Extras here: hops (little jumps in metres), scratch (paws at the ground), burst (gathers
## itself, then leaps up), shake (trembling in radians).
const DOING := {
	"swim": {"speed": 0.9, "turn": 0.4, "weave": 1.2, "roll": 0.1, "bob": 0.05, "rate": 3.0},
	"glide": {"speed": 0.85, "turn": 0.35, "bob": 0.3, "lean": 0.2, "rate": 1.0},
	"fly": {"speed": 1.3, "turn": 0.6, "bob": 0.4, "roll": 0.2, "rate": 2.2},
	"flutter": {"speed": 0.6, "turn": 0.9, "weave": 1.5, "bob": 0.3, "roll": 0.14, "rate": 7.0},
	"hover": {"turn": 0.3, "bob": 0.35, "rate": 1.3},
	"crawl": {"speed": 0.25, "low": 0.3, "weave": 0.8, "roll": 0.05, "rate": 5.0},
	"scuttle": {"speed": 1.0, "low": 0.26, "weave": 2.4, "roll": 0.06, "rate": 9.0},
	"slither": {"speed": 0.5, "low": 0.34, "weave": 2.2, "rate": 3.0},
	"hop": {"speed": 0.6, "turn": 0.3, "hops": 0.32, "low": 0.1, "rate": 5.0},
	"run": {"speed": 1.9, "turn": 0.6, "bob": 0.07, "lean": 0.05, "rate": 9.0},
	"walk": {"speed": 0.7, "turn": 0.3, "bob": 0.04, "roll": 0.07, "rate": 4.0},
	"stomp": {"speed": 0.45, "turn": 0.2, "bob": 0.14, "steps": true, "roll": 0.1, "rate": 2.6},
	"climb": {"speed": 0.25, "bob": 0.34, "steps": true, "lean": 0.26, "rate": 2.4},
	"dig": {"low": 0.24, "lean": 0.1, "scratch": true, "turn": 0.12, "rate": 8.0},
	"stalk": {"speed": 0.32, "low": 0.28, "stare": true, "rate": 1.2, "roll": 0.03},
	"rest": {"low": 0.46, "lean": 0.03, "rate": 0.6},
	"hide": {"low": 0.5, "grow": true, "rate": 0.4},
	"grow": {"low": 0.5, "grow": true, "roll": 0.06, "rate": 0.5},
	"sway": {"roll": 0.12, "lean": 0.04, "rate": 1.0},
	"spin": {"turn": 3.0, "roll": 0.04, "rate": 2.0},
	"tumble": {"speed": 0.8, "turn": 1.7, "low": 0.2, "roll": 0.2, "rate": 4.0},
	"burn": {"turn": 0.3, "weave": 0.8, "bob": 0.12, "low": 0.16, "grow": true, "roll": 0.1, "rate": 8.0},
	"erupt": {"low": 0.4, "burst": 1.0, "rate": 0.9},
	"float": {"speed": 0.3, "turn": 0.2, "roll": 0.13, "bob": 0.12, "rate": 1.2},
	"shine": {"turn": 0.6, "stare": true, "bob": 0.06, "rate": 0.8},
	"ring": {"roll": 0.26, "rate": 6.0},
	"tick": {"roll": 0.17, "turn": 0.12, "rate": 3.14},
	"pour": {"roll": 0.34, "pour": true, "paw": 0.6, "rate": 0.8},
	"sing": {"bob": 0.1, "lean": 0.14, "stare": true, "rate": 4.0},
	"drive": {"speed": 1.5, "turn": 0.55, "low": 0.14, "shake": 0.02, "roll": 0.05, "rate": 2.4},
	"chug": {"speed": 0.8, "turn": 0.2, "low": 0.1, "bob": 0.06, "steps": true, "rate": 6.0},
	"flow": {"speed": 0.5, "weave": 0.9, "roll": 0.08, "bob": 0.09, "rate": 1.4},
	"launch": {"low": 0.44, "burst": 1.6, "shake": 0.05, "rate": 0.7},
	"stand": {"lean": 0.03, "stare": true, "rate": 0.5},
	"shake": {"shake": 0.09, "low": 0.06, "rate": 1.0},
	"open": {"low": 0.34, "grow": true, "lean": 0.12, "rate": 0.8},
	"wave": {"paw": 1.0, "roll": 0.08, "rate": 2.4},
}


## Blends what a thing does into one act. The first counts most. No two things get quite the same.
static func made_of(doing: Array, seed_value: int) -> Dictionary:
	var out := {}
	var share := 1.0
	for what: Variant in doing:
		var d: Dictionary = DOING.get(what, {})
		for key: String in d:
			if d[key] is bool:
				if share == 1.0:
					out[key] = true
			elif key == "rate":
				out.rate = lerpf(d.rate, out.get("rate", d.rate), 0.7 if share < 1.0 else 0.0)
			else:
				out[key] = lerpf(out.get(key, 0.0), d[key], share) if share < 1.0 else d[key]
		share = 0.35
	if out.is_empty():
		out = DOING.stand.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for key: String in out:
		if out[key] is float:
			out[key] = snappedf(out[key] * rng.randf_range(0.82, 1.18), 0.001)
	return out
