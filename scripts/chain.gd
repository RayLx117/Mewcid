class_name Chain
extends RefCounted
## What comes after what. Every time one thing follows another, the thread from the first to the second gets thicker, more so if
## it felt good. After some weeks of that it doesn't have to think: it drew something, so now it goes and sits by the river. That's how
## a day gets its own shape, and no two of them get the same. A thread nothing goes along any more gets thin again.
##
## The same net learns what you do: where you go after where you were. See foresees() and with_you.gd.

const MOST := 60                # things it can know about
const FADES := 0.985            # what is left of the others each time one gets thicker

var threads := {}               # what -> {what came next: 0 to 1}
var times := {}                 # what -> how often it was there
var last := ""


## Now this. good: how it felt, -1 to 1. Returns how sure it had been that this comes next.
func then(what: String, good := 0.0) -> float:
	var knew := 0.0
	if last != "" and last != what:
		var next: Dictionary = threads.get(last, {})
		knew = sure(last, what)
		for other: String in next.keys():
			next[other] *= FADES
			if next[other] < 0.02:
				next.erase(other)
		next[what] = clampf(next.get(what, 0.0) + (0.16 + 0.12 * good) * (1.0 - next.get(what, 0.0)), 0.0, 1.0)
		threads[last] = next
		times[last] = times.get(last, 0) + 1
	last = what
	if threads.size() > MOST:
		var least: String = threads.keys()[0]
		for name: String in threads:
			if times.get(name, 0) < times.get(least, 0) and name != last:
				least = name
		threads.erase(least)
		times.erase(least)
	return knew


## How sure it is that this one follows, 0 to 1.
func sure(what: String, next: String) -> float:
	var all: Dictionary = threads.get(what, {})
	if not all.has(next):
		return 0.0
	var sum := 0.25 # there is always a chance of something else
	for v: float in all.values():
		sum += v
	return all[next] / sum * minf(times.get(what, 0) / 6.0, 1.0)


## What it expects next, or "" if it can't say. from: how sure it has to be.
func foresees(from := 0.4) -> String:
	var best := ""
	for next: String in threads.get(last, {}):
		if sure(last, next) >= from and (best == "" or sure(last, next) > sure(last, best)):
			best = next
	return best


## What usually comes next pulls a bit more.
func weigh(wishes: Dictionary) -> void:
	for what: String in wishes:
		wishes[what] *= 1.0 + 1.2 * sure(last, what)


## The firmest rows: [["drawing", "wander", 0.6], ...]
func rows(from := 0.4, many := 5) -> Array:
	var out := []
	for a: String in threads:
		for b: String in threads[a]:
			if sure(a, b) >= from:
				out.append([a, b, sure(a, b)])
	out.sort_custom(func(x: Array, y: Array) -> bool: return x[2] > y[2])
	return out.slice(0, many)


func to_data() -> Dictionary:
	return {"threads": threads.duplicate(true), "times": times.duplicate(), "last": last}


func from_data(d: Variant) -> void:
	if not d is Dictionary or not d.get("threads") is Dictionary:
		return
	for a: Variant in d.threads:
		if a is String and a.length() < 40 and d.threads[a] is Dictionary and threads.size() < MOST:
			var next := {}
			for b: Variant in d.threads[a]:
				if b is String and b.length() < 40 and d.threads[a][b] is float and is_finite(d.threads[a][b]):
					next[b] = clampf(d.threads[a][b], 0.0, 1.0)
			threads[a] = next
	for a: Variant in d.times if d.get("times") is Dictionary else {}:
		if a is String and d.times[a] is float and is_finite(d.times[a]):
			times[a] = clampi(int(d.times[a]), 0, 1000000)
	last = d.last if d.get("last") is String else ""
