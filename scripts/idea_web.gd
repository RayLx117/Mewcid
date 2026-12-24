class_name IdeaWeb
extends RefCounted
## A small net of nerves for ideas. Every thing, place and deed it has met is a spot in it. What it lives through together grows
## a thread between the spots, and the thread gets thicker each time. When one spot wakes up, because it reads the word,
## stands in front of the thing or hears you say it, some of that runs along the threads and wakes its neighbours.
##
## So nobody tells it what to think of next. It stands by the river it built, and the canoe it read about yesterday gets
## warm by itself. What never wakes up fades, and is let go in the end.

const MOST := 280               # spots
const TIES := 14                # threads from one of them
const BEAT := 2.0               # seconds
const FLOWS := 0.03             # how much runs out along all its threads at each beat. Less than it loses, or it never calms down
const COOLS := 0.96              # what is left of being awake after a beat
const AWAKE := 6.0              # so much can be awake at a time. The rest is pushed down

var spots := {}                 # name -> {"on": 0 to 1, "ties": {name: 0 to 1}, "is": "do", "thing" or "place", "met": how often}

var _since := 0.0
var _by := {}                   # name -> who woke it last, to know why something came to its mind


func has(name: String) -> bool:
	return spots.has(name)


func warmth(name: String) -> float:
	return spots[name].on if spots.has(name) else 0.0


func _spot(name: String, what := "thing") -> Dictionary:
	if not spots.has(name):
		spots[name] = {"on": 0.0, "ties": {}, "is": what, "met": 0}
		_let_go()
	return spots[name]


## Something reminds it of that. name has to be known already, or be new and named with what it is.
func wake(name: String, much: float, what := "") -> void:
	if name == "" or name.length() > 60 or what == "" and not spots.has(name):
		return
	var s := _spot(name, what if what != "" else "thing")
	s.on = clampf(s.on + much * (1.0 - s.on), 0.0, 1.0)
	_by.erase(name)


## They belonged together just now. names: {name: what it is}.
func together(names: Dictionary, much: float) -> void:
	var all := names.keys().filter(func(n: String) -> bool: return n != "" and n.length() <= 60)
	for n: String in all:
		_spot(n, names[n]).met += 1
		wake(n, much)
	for i in all.size():
		for k in range(i + 1, all.size()):
			_tie(all[i], all[k], much * 0.5)


func _tie(a: String, b: String, much: float) -> void:
	if a == b or not spots.has(a) or not spots.has(b):
		return
	for pair: Array in [[a, b], [b, a]]:
		var ties: Dictionary = spots[pair[0]].ties
		ties[pair[1]] = snappedf(clampf(ties.get(pair[1], 0.0) + much * (1.0 - ties.get(pair[1], 0.0)), 0.0, 1.0), 0.001)
		if ties.size() > TIES:
			var least: String = ties.keys()[0]
			for n: String in ties:
				if ties[n] < ties[least]:
					least = n
			ties.erase(least)


func tie(a: String, b: String) -> float:
	return spots[a].ties.get(b, 0.0) if spots.has(a) else 0.0


func tick(delta: float) -> void:
	_since += delta
	if _since >= BEAT:
		_since = fmod(_since, BEAT)
		beat()


## It runs along the threads, and everything cools a bit.
func beat() -> void:
	var comes := {}
	var most := {}
	for n: String in spots:
		var on: float = spots[n].on
		if on < 0.08:
			continue
		var all := 0.0
		for to: String in spots[n].ties:
			all += spots[n].ties[to]
		for to: String in spots[n].ties:
			var much: float = on * spots[n].ties[to] / maxf(all, 1.0) * FLOWS
			comes[to] = comes.get(to, 0.0) + much
			if much > most.get(to, 0.0):
				most[to] = much
				if warmth(to) < 0.3 and on > 0.25:
					_by[to] = n
	var sum := 0.0
	for n: String in spots:
		var s: Dictionary = spots[n]
		var got: float = comes.get(n, 0.0)
		if s.on == 0.0 and got == 0.0:
			continue
		s.on = clampf(s.on * COOLS + got * (1.0 - s.on), 0.0, 1.0)
		if s.on < 0.004:
			s.on = 0.0
		sum += s.on
	if sum > AWAKE: # it can't think of everything at once
		for n: String in spots:
			spots[n].on *= AWAKE / sum
	# What is awake at the same time grows together a little, by itself.
	var up := warmest("", 5, 0.4)
	for i in up.size():
		for k in range(i + 1, up.size()):
			if tie(up[i], up[k]) > 0.0:
				_tie(up[i], up[k], 0.006)


## What is most awake now. what: "do", "thing", "place" or "" for all.
func warmest(what := "", many := 6, from := 0.12) -> Array:
	var all := spots.keys().filter(func(n: String) -> bool: return spots[n].on >= from and (what == "" or spots[n]["is"] == what))
	all.sort_custom(func(a: String, b: String) -> bool: return spots[a].on > spots[b].on)
	return all.slice(0, many)


## What it has the thickest threads to.
func neighbours(name: String, many := 8) -> Array:
	if not spots.has(name):
		return []
	var ties: Dictionary = spots[name].ties
	var all := ties.keys()
	all.sort_custom(func(a: String, b: String) -> bool: return ties[a] > ties[b])
	return all.slice(0, many)


## Every idea a sentence touches wakes up, and those it names in one breath belong together a little more.
func hears(said: String, much := 0.35) -> void:
	var text := " %s " % said.to_lower()
	var there := {}
	for n: String in spots:
		if (text.contains(" %s " % n) or text.contains(" %s" % n) and text.substr(text.find(" %s" % n) + n.length() + 1, 1) in ["s", ".", ",", "?", "!", "'"]):
			there[n] = spots[n]["is"]
	if there.size() > 1:
		together(there, much)
	elif there.size() == 1:
		wake(there.keys()[0], much)


## Who woke it up: "river" made it think of "canoe". "" if it came by itself.
func because_of(name: String) -> String:
	return _by.get(name, "") if spots.has(_by.get(name, "")) else ""


## The way from one idea to another, over the thickest threads: ["wind", "kite", "string"]. [] if there is none within a few steps.
func way(from: String, to: String, most := 5) -> Array:
	if not spots.has(from) or not spots.has(to):
		return []
	var best := {from: 1.0}
	var back := {}
	var open := [from]
	for step in most:
		var next := []
		for n: String in open:
			for t: String in spots[n].ties:
				if not spots.has(t):
					continue
				var much: float = best[n] * spots[n].ties[t]
				if much > best.get(t, 0.0) + 0.001:
					best[t] = much
					back[t] = n
					if not next.has(t):
						next.append(t)
		open = next
	if not back.has(to):
		return []
	var out := [to]
	while out[0] != from and out.size() < 12:
		out.push_front(back[out[0]])
	return out


## Asleep, with nothing coming in, it wanders through what the day left. Where it passes gets firmer, and the two ends of the
## way get a thread of their own: that's how things meet in a dream that never met. Returns where it came by.
func dream(rng: RandomNumberGenerator, steps := 5) -> Array:
	var all := spots.keys().filter(func(n: String) -> bool: return not spots[n].ties.is_empty())
	if all.is_empty():
		return []
	var at: String = all[0]
	var most := -1.0
	for n: String in all:
		var pull: float = spots[n].on + 0.06 * minf(spots[n].met, 6.0) + 0.7 * rng.randf()
		if pull > most:
			most = pull
			at = n
	var out := [at]
	for i in steps:
		var on: Array = spots[at].ties.keys().filter(func(t: String) -> bool: return spots.has(t) and not out.has(t))
		if on.is_empty():
			break
		var sum := 0.0
		for t: String in on:
			sum += spots[at].ties[t]
		var r := rng.randf() * sum
		var next: String = on[-1]
		for t: String in on:
			r -= spots[at].ties[t]
			if r <= 0.0:
				next = t
				break
		_tie(at, next, 0.05)
		at = next
		out.append(at)
	if out.size() > 2:
		_tie(out[0], out[-1], 0.12)
	return out


## Too many. What was met least and sleeps deepest goes.
func _let_go() -> void:
	while spots.size() > MOST:
		var least := ""
		var worth := INF
		for n: String in spots:
			var w: float = 3.0 * spots[n].on + 0.3 * minf(spots[n].met, 8.0) + 0.1 * spots[n].ties.size()
			if w < worth and n != spots.keys()[-1]:
				worth = w
				least = n
		_forget(least)


func _forget(name: String) -> void:
	spots.erase(name)
	for n: String in spots:
		spots[n].ties.erase(name)


## A day later: threads nothing went along get thinner.
func new_day() -> void:
	for n: String in spots:
		var ties: Dictionary = spots[n].ties
		for t: String in ties.keys():
			ties[t] = snappedf(ties[t] * 0.94, 0.001)
			if ties[t] < 0.03 or not spots.has(t):
				ties.erase(t)


func to_data() -> Dictionary:
	var out := {}
	for n: String in spots:
		var s: Dictionary = spots[n]
		if not s.ties.is_empty() or s.met > 0:
			out[n] = {"is": s["is"], "met": s.met, "on": snappedf(s.on, 0.01), "ties": s.ties.duplicate()}
	return out


func from_data(d: Variant) -> void:
	if not d is Dictionary:
		return
	for n: Variant in d:
		var s: Variant = d[n]
		if spots.size() < MOST and n is String and n.length() <= 60 and Gate.kind_words(n) and s is Dictionary and s.get("is") in ["do", "thing", "place"] and s.get("met") is float and s.get("on") is float and s.get("ties") is Dictionary:
			var ties := {}
			for t: Variant in s.ties:
				if t is String and d.has(t) and s.ties[t] is float and is_finite(s.ties[t]) and ties.size() < TIES:
					ties[t] = clampf(s.ties[t], 0.0, 1.0)
			spots[n] = {"on": clampf(s.on, 0.0, 1.0), "ties": ties, "is": s["is"], "met": clampi(int(s.met), 0, 100000)}
	for n: String in spots:
		for t: String in spots[n].ties.keys():
			if not spots.has(t):
				spots[n].ties.erase(t)
