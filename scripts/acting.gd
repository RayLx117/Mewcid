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
	var wave := sin(time * act.get("rate", 1.0))
	var lift := absf(wave) if act.get("steps", false) else 0.5 + wave * 0.5
	var roll := maxf(wave, 0.0) if act.get("pour", false) else wave
	var low := 0.5 - 0.5 * wave if act.get("grow", false) else 1.0
	return Vector4(act.get("bob", 0.0) * lift, act.get("roll", 0.0) * roll,
			act.get("lean", 0.0) * cos(time * act.get("rate", 1.0)), act.get("low", 0.0) * low)
