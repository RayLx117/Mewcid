class_name Front
extends RefCounted
## How a house looks from outside, thought through before anything is built. He draws a stack of them and judges each one the way
## somebody does who has looked at a lot of houses:
##   outline   you should know it from far away, by its shape against the sky
##   a leader  one thing is the most important, everything else steps back for it
##   depth     walls have layers: what stands out throws a shadow, what lies back is quiet
##   rhythm    what repeats does so in even steps, and the windows stand between the beats
##   balance   something heavy on one side is held by something on the other
##   it fits   the shape goes with the roof, the stone and what the house is for
## The best one is built, and he knows why it is the best one (see says).
##
## In a plan: "front": {"lead", "mass", "at": [side x, side z], "size", "up", "order", "cornice", "door", "dormers", "oriel", "balcony",
## "chimney", "lantern", "score", "says": [...]}

const LEADS := ["tower", "stacked", "gable", "portal", "oriel", "roof"]
const ORDERS := ["plain", "pilasters", "quoins", "buttresses"]
const DOORS := ["plain", "canopy", "portal"]
const DRAFTS := 26
const HIGH := 100              # as side: after the roof
const WISHES := [
	["(?:bell |corner |look-?out |watch ?)?towers?|turrets?|steeples?|spires?", "tower"],
	["another (?:house|room|one) on (?:top|it)|house on (?:top|it)|stacked|penthouse|(?:roof )?terraces?|set-?backs?|tiers|tiered|layers|like a wedding cake", "stacked"],
	["gables?|gabled front|pediments?|pointy (?:part|front|bit)", "gable"],
	["porticos?|(?:grand|big|huge|fancy|proper) (?:door|entrance|doorway|entry|gate)", "portal"],
	["oriels?|bay windows?|bow windows?|window (?:that )?(?:sticks?|leans?|pokes?|sticking|leaning) out", "oriel"],
	["dormers?|dormer windows?|cupolas?|roof lanterns?|windows? (?:in|on) the roof|attic windows?", "roof"],
]

static func can_have(plan: Dictionary) -> bool:
	return plan.get("kind", "") == "house" and not plan.has("bent") and plan.get("sort", "") in ["house", "studio"] and not plan.openings.is_empty()


## It has its towers already.
static func _is_crowned(plan: Dictionary) -> bool:
	return plan.get("top", "") in ["clock", "turrets"]


# --- Thinking ------------------------------------------------------------------------------------

## What somebody said about how it looks from outside: {"lead", "not"}, each "" if nothing.
static func wish(words: String) -> Dictionary:
	var out := {"lead": "", "not": ""}
	for row: Array in WISHES:
		var hit := YourWords._has("(\\b(?:no|not|without|remove|drop|lose|minus|less|take (?:off|away)|get rid of|don'?t want)\\b(?:(?!\\b(?:and|but|with)\\b)[a-z' ]){0,18})?\\b(?:%s)\\b" % row[0], words)
		if hit and hit.get_string(1) != "":
			out.not = row[1]
		elif hit and out.lead == "":
			out.lead = row[1]
	return out


## The best of a stack of drafts, or {} if this one doesn't get any. likes: {lead: how much he is for it, or against it}.
static func think(plan: Dictionary, rng: RandomNumberGenerator, about := "", wants := "", likes := {}) -> Dictionary:
	if not can_have(plan):
		return {}
	var best := {}
	var most := -INF
	for i in DRAFTS:
		var d := _draft(plan, rng, wants)
		var s := judge(plan, d)
		s += clampf(float(likes.get(d.lead, 0.0)), -9.0, 0.6) + rng.randf() * 0.35 + (6.0 if d.lead == wants else 0.0)
		if s > most:
			most = s
			best = d
	best.score = snappedf(most, 0.01)
	best.says = _says(plan, best, about)
	return best


static func _draft(plan: Dictionary, rng: RandomNumberGenerator, wants: String) -> Dictionary:
	var m: Dictionary = plan.manner
	var half := Blueprint.area_of(plan).size * 0.5
	var small := minf(half.x, half.y)
	var lead: String = wants if LEADS.has(wants) and rng.randf() < 0.8 else LEADS[rng.randi() % LEADS.size()]
	var sloped: bool = m.roof in ["gable", "hip", "barrel", "pagoda"]
	var tall := _upstairs(plan)
	var d := {"lead": lead, "mass": "plain", "at": [1 if rng.randf() < 0.5 else -1, 1 if rng.randf() < 0.5 else -1], "size": 0.0, "up": 0.0,
		"order": ORDERS[rng.randi() % ORDERS.size()] if m.columns == "none" else "plain", "cornice": rng.randi() % 3, "door": DOORS[rng.randi() % DOORS.size()], "dormers": 0, "oriel": -1, "balcony": false, "chimney": rng.randf() < 0.4, "lantern": false}
	match lead:
		"tower":
			d.mass = "tower"
			d.size = snappedf(clampf(small * rng.randf_range(0.5, 0.75), 2.2, 3.8), 0.1)
			d.up = snappedf(rng.randf_range(2.6, 4.2) + small * rng.randf_range(0.1, 0.5), 0.1)
		"stacked":
			d.mass = "stacked"
			d.size = snappedf(rng.randf_range(0.5, 0.74), 0.01)
			d.up = snappedf(rng.randf_range(2.1, 3.1), 0.1)
		"gable":
			d.mass = "gable"
			d.size = snappedf(clampf(small * rng.randf_range(0.8, 1.25), 3.8, 6.4), 0.1)
			d.up = snappedf(d.size * rng.randf_range(0.42, 0.66), 0.1)
		"portal": d.door = "portal"
		"roof":
			d.dormers = rng.randi_range(1, 3) if m.roof in ["gable", "barrel"] else 0
			d.lantern = true
	if lead != "roof" and m.roof in ["gable", "barrel"] and rng.randf() < 0.3 and d.mass != "stacked":
		d.dormers = rng.randi_range(1, 2)
	if sloped and lead in ["portal", "oriel"] and rng.randf() < 0.35:
		d.lantern = true
	if lead == "oriel" or tall and rng.randf() < 0.25:
		d.oriel = _side_for(plan, rng)
	if tall and rng.randf() < 0.45:
		d.balcony = true
	if d.mass == "stacked" or m.roof == "open":
		d.chimney = false
	if _is_crowned(plan):
		d.merge({"lead": "oriel" if lead == "oriel" else "portal", "mass": "plain", "dormers": 0, "lantern": false, "chimney": false}, true)
		if d.lead == "portal":
			d.door = "portal"
		if d.order == "quoins":
			d.order = "plain"
	return d


static func _upstairs(plan: Dictionary) -> bool:
	return int(plan.get("rise", 0)) > 0 or not plan.get("loft", {}).is_empty()


static func _door_side(plan: Dictionary) -> int:
	return Blueprint.side_of(Blueprint.area_of(plan), Vector2(plan.openings[0][0], plan.openings[0][1]))


## The wall somebody comes up to, or one beside it.
static func _side_for(plan: Dictionary, rng: RandomNumberGenerator) -> int:
	return _door_side(plan) if rng.randf() < 0.6 else (_door_side(plan) + (1 if rng.randf() < 0.5 else 3)) % 4


## How much of it one sees, in square metres: [lead or not, name, how much].
static func _weights(plan: Dictionary, d: Dictionary) -> Array:
	var half := Blueprint.area_of(plan).size * 0.5
	var out := []
	match d.mass:
		"tower": out.append(["tower", d.size * (d.up + 2.4)])
		"stacked": out.append(["stacked", minf(half.x, half.y) * 2.0 * d.size * (d.up + 0.8)])
		"gable": out.append(["gable", d.size * d.up * 0.9])
	if d.door == "portal":
		out.append(["portal", 9.0])
	elif d.door == "canopy":
		out.append(["canopy", 2.4])
	if d.oriel >= 0:
		out.append(["oriel", 7.0 if d.lead == "oriel" else 5.0])
	if d.dormers > 0 or d.lantern:
		out.append(["roof", d.dormers * 2.2 + (3.0 if d.lantern else 0.0)])
	if d.balcony:
		out.append(["balcony", 3.2])
	if d.chimney:
		out.append(["chimney", 1.4])
	return out


## From about -2 to 4. Every line is something one can see.
static func judge(plan: Dictionary, d: Dictionary) -> float:
	var m: Dictionary = plan.manner
	var half := Blueprint.area_of(plan).size * 0.5
	var high := Blueprint.height_of(plan)
	var s := 0.0
	var all := _weights(plan, d)
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	# A leader, and nobody who argues with it.
	if all.is_empty() or all[0][0] != d.lead:
		s -= 1.2
	else:
		s += clampf(all[0][1] / ((all[1][1] if all.size() > 1 else 1.0) + 0.5) - 1.0, 0.0, 1.6) * 0.7
	# The outline: not a box, and not a needle.
	var top := high
	match d.mass:
		"tower": top = high + d.up + 2.0
		"stacked": top = high + d.up + 1.2
		"gable": top = high + d.up
		_: top = high + (1.4 if m.roof in ["gable", "hip", "dome", "pagoda", "barrel"] else 0.3) + (1.2 if d.lantern else 0.0)
	var up := top / maxf(minf(half.x, half.y) * 2.0, 1.0)
	s += 1.0 - absf(clampf(top / high, 1.0, 3.0) - 1.9) - maxf(up - 1.7, 0.0)
	# Depth: how many layers a wall has.
	s += 0.25 * float(int(d.order != "plain" or m.columns != "none") + int(d.cornice > 0) + int(d.cornice > 1) + int(d.oriel >= 0 or d.balcony) + int(d.door != "plain"))
	# Too much of everything is loud.
	s -= maxf(all.size() - 3, 0) * 0.45
	s += {"portal": 0.1, "oriel": 0.6, "roof": 0.9, "stacked": 0.1}.get(d.lead, 0.0) # quiet ones have it harder up to here
	# Balance.
	if d.mass == "tower":
		var out := Blueprint.out_of(_door_side(plan))
		s += 0.35 if Vector2(d.at[0], d.at[1]).dot(out) > 0.0 else -0.5 # where one sees it when one comes
		s += 0.25 if d.chimney or d.oriel >= 0 else 0.0
	if d.mass == "gable" and absf(_door_at(plan)) < 1.2:
		s += 0.3
	# What goes with what.
	var with := {"tower": ["battlements", "pointed", "gable", "hip", "skyline"], "stacked": ["flat", "pagoda", "hip", "open", "butterfly"], "gable": ["gable", "flat", "hip", "pointed"], "portal": ["arch", "row", "round", "dome", "flat"], "oriel": ["gable", "flat", "tall", "hip"], "roof": ["gable", "barrel", "dome", "hip"]}
	for key: String in ["roof", "opening", "crown", "columns", "pane"]:
		if m[key] in with.get(d.lead, []):
			s += 0.22
	if d.order == "buttresses":
		s += 0.35 if m.opening == "pointed" or m.crown == "finials" else -0.35
	if d.order == "quoins":
		s += 0.15 if m.wide > 0.7 else -0.1
	if d.mass == "gable" and m.roof == "dome": # it would drown in it
		s -= 1.0
	if plan.has("figure") and d.mass == "gable": # there already stands somebody
		s -= 2.0
	if d.lead == "roof" and not m.roof in ["gable", "barrel", "hip", "dome", "pagoda"]:
		s -= 2.0
	if d.lead == "oriel" and not _upstairs(plan) and high < 3.6:
		s -= 1.5
	if d.mass != "plain" and minf(half.x, half.y) < 3.0 and d.mass != "stacked":
		s -= 0.4
	return s


static func _door_at(plan: Dictionary) -> float:
	var side := _door_side(plan)
	return (Vector2(plan.openings[0][0], plan.openings[0][1]) - Blueprint.area_of(plan).get_center()).dot(Blueprint.along(side))


## Why it is like that, in his words.
static func _says(plan: Dictionary, d: Dictionary, about: String) -> Array:
	var out := []
	match d.lead:
		"tower": out.append("the tower is the boss. everything else is a bit lower, so nobody argues.")
		"stacked": out.append("a small house stands on a big one. so it gets lighter the higher you look.")
		"gable": out.append("the pointy part says where the door is. you can see it from the street.")
		"portal": out.append("the door is the most important part. so it got a frame, and the walls got nothing to say.")
		"oriel": out.append("one window leans out to look down the street. the others stay in line for it.")
		"roof": out.append("the roof does the talking. the walls just hold it up and are quiet.")
	match d.order:
		"pilasters": out.append("the thin pillars are the beat. window, pillar, window, pillar. you can clap it.")
		"quoins": out.append("the big stones at the corners hold it together. for the eye. the wall holds without them.")
		"buttresses": out.append("the fat pillars push back. a high wall wants to lean out, and they say no.")
	if d.mass == "tower" and (d.chimney or d.oriel >= 0):
		out.append("the tower is heavy on one side, so the other side got something too. like carrying two buckets.")
	if d.cornice > 0:
		out.append("the edge under the roof sticks out. it draws a line of shadow, so the wall knows where to stop.")
	if about != "" and d.lead in ["stacked", "tower", "roof"] and Cards.can_make(about):
		out.append("the light comes in high up, so the %s gets no sun in the eyes." % about)
	out.append("i drew %d of them. this was the only one i could draw again with closed eyes." % DRAFTS)
	return out


static func is_sound(d: Variant) -> bool:
	if not d is Dictionary or not LEADS.has(d.get("lead")) or not d.get("mass") in ["plain", "tower", "stacked", "gable"] or not ORDERS.has(d.get("order")) or not DOORS.has(d.get("door")):
		return false
	for key: String in ["size", "up", "cornice", "dormers", "oriel"]:
		if not (d.get(key) is float or d.get(key) is int) or not is_finite(d[key]) or absf(d[key]) > 9.0:
			return false
	d.oriel = int(d.oriel)
	d.cornice = int(d.cornice)
	d.dormers = clampi(int(d.dormers), 0, 3)
	for key: String in ["balcony", "chimney", "lantern"]:
		if not d.get(key) is bool:
			return false
	return d.oriel < 4 and d.get("at") is Array and d.at.size() == 2 and d.at.all(func(v: Variant) -> bool: return (v is float or v is int) and absf(v) == 1) and d.get("says") is Array and d.says.all(func(v: Variant) -> bool: return v is String)


## What a question about a part of it gets for an answer, or "". cat: it's the cat who answers.
static func why(plan: Dictionary, said: String, cat := false) -> String:
	var d: Dictionary = plan.get("front", {})
	if d.is_empty():
		return ""
	var it := ""
	var rows := {
		"tower": [d.mass == "tower", "towers?|turret|spire", "so you can find your way home from far away. one tall thing is enough. two would fight.", "he says it's the boss of the house. i say it's where the light sleeps."],
		"stacked": [d.mass == "stacked", "(?:little |small |second |other |upper )?(?:house|room|box|part) on (?:top|it|the roof)|terrace|upper part", "a big box is heavy to look at. a small one on it makes it breathe.", "the big house has a small house. maybe the small one has one, too. too small to see."],
		"gable": [d.mass == "gable", "gable|triangle|pointy (?:part|bit|thing)|pediment", "it points at the door. nobody ever asks where to go in.", "it's an eyebrow. the house is a bit surprised."],
		"portal": [d.door == "portal", "(?:big |huge |fancy )?(?:frame|portal|portico|entrance)|big door|pillars? (?:at|by|next to) the door", "going in should feel like something. so the door is bigger than you need.", "it makes me feel tall when i go in."],
		"canopy": [d.door == "canopy", "canopy|awning|(?:little |small )?roof over the door", "you stand there and look for your key. now you do it dry.", "that's where i wait. it's a good place to wait."],
		"oriel": [d.oriel >= 0, "(?:bay |oriel |bow )?window (?:that )?(?:sticks?|leans?|sticking|leaning|pokes?|poking) out|bay window|oriel", "from there you see the whole street without going out. i thought of the cat.", "i can see both ends of the street from there. he knew that."],
		"balcony": [d.balcony, "balcon(?:y|ies)", "a wall with nothing on it is boring, and flowers need somewhere to look down from.", "the flowers live up there. they see more than me."],
		"dormers": [d.dormers > 0, "dormers?|(?:little |small )?windows? (?:in|on) the roof|roof windows?", "under the roof it's dark. so i gave the roof eyes.", "the roof has eyes. they're friendly ones."],
		"lantern": [d.lantern, "cupola|lantern|(?:lamp|light|thing|box) on (?:top of )?the roof", "the light comes in from the very top, and at night it goes back out.", "it's a lamp for the sky. so it finds us."],
		"chimney": [d.chimney, "chimney", "the other side was heavy. so this side got something, too. also: smoke.", "nothing comes out of it. i checked. three times."],
		"cornice": [d.cornice > 0, "cornice|(?:edge|ledge|line|teeth|dots) (?:under|below|at|along) the roof", "it draws a line of shadow. so the wall knows where to stop.", "those are the house's teeth. it doesn't bite."],
		"order": [d.order != "plain", "pillars?|columns?|pilasters?|buttress(?:es)?|(?:big |fat )?(?:corner stones?|stones? (?:at|on) the corners?)", {"pilasters": "window, pillar, window, pillar. it's a beat. you can clap it.", "quoins": "corners get bumped the most. so they get the big stones.", "buttresses": "a high wall wants to lean out. they push back."}.get(d.order, ""), "i count them when i walk along. it's always the same number. i like that."],
	}
	for key: String in rows:
		if rows[key][0] and YourWords._has("\\b(?:%s)\\b" % rows[key][1], said):
			it = rows[key][3 if cat else 2]
			break
		if YourWords._has("\\bwhy (?:does|is|do|did|are)\\b.*\\b(?:%s)\\b" % rows[key][1], said) and not key in ["portal", "order", "cornice", "stacked"]:
			it = "there's none on this one. i looked twice. ask him for one!" if cat else "there isn't one here. should there be? say it, i have my pencil."
	return it


## In a few words, for his notebook.
static func told(d: Dictionary) -> String:
	return {"tower": "a tower on one corner", "stacked": "a small house on top of it", "gable": "a gable over the door", "portal": "a big frame around the door", "oriel": "a window that leans out", "roof": "a roof with windows of its own"}.get(d.get("lead", ""), "")


# --- What gets built -----------------------------------------------------------------------------

static func blocks(out: Array, plan: Dictionary, half: Vector2, high: float, colors: Array, rng: RandomNumberGenerator) -> void:
	var d: Dictionary = plan.front
	_order(out, plan, d, half, high, colors)
	_cornice(out, plan, d, half, high, colors)
	match d.mass:
		"tower": _tower(out, plan, d, half, high, colors, rng)
		"stacked": _stacked(out, plan, d, half, high, colors, rng)
		"gable": _gable(out, plan, d, half, high, colors)
	match d.door:
		"portal": _portal(out, plan, half, high, colors)
		"canopy": _canopy(out, plan, half, colors)
	if d.oriel >= 0:
		_oriel(out, plan, d, half, high, colors)
	if d.balcony:
		_balcony(out, plan, half, high, colors)
	if d.dormers > 0:
		_dormers(out, plan, d, half, high, colors)
	if d.lantern and d.mass != "stacked":
		_lantern(out, plan, half, high, colors)
	if d.chimney:
		_chimney(out, plan, d, half, high, colors)


static func _b(out: Array, stage: int, at: Vector3, size: Vector3, color: Color, shade: float, lamp := 0.0, cover := false, side := 0) -> void:
	Blueprint._add(out, stage, at, size, color, shade, lamp, cover, 0.0, side)


## What stands out of the wall in even steps.
static func _order(out: Array, plan: Dictionary, d: Dictionary, half: Vector2, high: float, colors: Array) -> void:
	if d.order == "plain":
		return
	var m: Dictionary = plan.manner
	if d.order == "quoins":
		for side in 4:
			for end: float in [-1.0, 1.0]:
				var y: float = m.plinth
				var i := 0
				while y < high - 0.5:
					var wide := 0.78 if i % 2 == (0 if end > 0.0 else 1) else 0.5
					var t := end * (Blueprint._long(half, side) + 0.2 - wide * 0.5)
					_b(out, 2, Blueprint._at(half, side, t, y + 0.23, 0.05), Blueprint._wide(side, Blueprint.THICK + 0.16, 0.42, wide), colors[1], 0.86 + 0.05 * (i % 2), 0.0, false, side)
					y += 0.46
					i += 1
		return
	for side in 4:
		var glass := Blueprint.windows(plan, side, half)
		var holes := Blueprint.holes(plan, side)
		for r: Array in Blueprint.runs_of(plan):
			if int(r[0]) != side:
				continue
			var beats: Array[float] = []
			var here := []
			for g: Array in glass:
				if g[0] > r[1] and g[0] < r[2] and g[2] < 1.6: # downstairs
					here.append(g)
			here.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
			var before: float = r[1]
			for g: Array in here:
				beats.append((before + g[0] - g[1]) * 0.5 if before > r[1] else maxf(r[1] + 0.35, g[0] - g[1] - 0.55))
				before = g[0] + g[1]
			beats.append(minf(r[2] - 0.35, before + 0.55) if not here.is_empty() else (r[1] + r[2]) * 0.5)
			for t in beats:
				if absf(t) > Blueprint._long(half, side) - 0.4 or holes.any(func(h: Array) -> bool: return t > h[0] - 0.55 and t < h[1] + 0.55) or glass.any(func(g: Array) -> bool: return absf(g[0] - t) < g[1] + 0.16):
					continue
				if d.order == "pilasters":
					_b(out, 2, Blueprint._at(half, side, t, high * 0.5 - 0.1, 0.08), Blueprint._wide(side, Blueprint.THICK + 0.16, high - 0.3, 0.32), colors[1], 0.84, 0.0, false, side)
					_b(out, 2, Blueprint._at(half, side, t, 0.3, 0.12), Blueprint._wide(side, Blueprint.THICK + 0.22, 0.6, 0.46), colors[1], 0.72, 0.0, false, side)
					_b(out, 2, Blueprint._at(half, side, t, high - 0.42, 0.12), Blueprint._wide(side, Blueprint.THICK + 0.24, 0.18, 0.5), colors[1], 0.95, 0.0, false, side)
				else:
					for k in 3:
						var from := high * k / 3.4
						_b(out, 2, Blueprint._at(half, side, t, from + high / 6.8, 0.26 - k * 0.07), Blueprint._wide(side, Blueprint.THICK + 0.42 - k * 0.12, high / 3.4, 0.42 - k * 0.03), colors[0].lerp(colors[1], 0.5), 0.68 + 0.06 * k, 0.0, false, side)
						_b(out, 2, Blueprint._at(half, side, t, from + high / 3.4, 0.28 - k * 0.07), Blueprint._wide(side, Blueprint.THICK + 0.44 - k * 0.12, 0.1, 0.48 - k * 0.03), colors[1], 0.95, 0.0, false, side)
					for k in 3:
						_b(out, 6, Blueprint._at(half, side, t, high + 0.2 + k * 0.36, 0.1), Vector3.ONE * (0.32 - k * 0.1) + Vector3(0, 0.1, 0), colors[1], 0.9, 0.0, true, side)


static func _cornice(out: Array, plan: Dictionary, d: Dictionary, half: Vector2, high: float, colors: Array) -> void:
	if d.cornice < 1:
		return
	for side in 4:
		var long := Blueprint._long(half, side)
		var n := maxi(roundi(long * 2.0 / 2.6), 1)
		for i in n:
			var t := -long + long * 2.0 * (i + 0.5) / n
			_b(out, 3, Blueprint._at(half, side, t, high - 0.06, 0.13), Blueprint._wide(side, Blueprint.THICK + 0.38, 0.16, long * 2.0 / n + (0.36 if i in [0, n - 1] else 0.0)), colors[1], 0.98, 0.0, false, side)
		if d.cornice > 1:
			var k := maxi(roundi(long * 2.0 / 0.46), 3)
			for i in k:
				_b(out, 3, Blueprint._at(half, side, -long + long * 2.0 * (i + 0.5) / k, high - 0.24, 0.2), Blueprint._wide(side, 0.2, 0.18, 0.2), colors[1], 0.86, 0.0, false, side)
	# And a thin line where the next floor begins.
	if _upstairs(plan):
		var floors := roundi((high - plan.manner.high) / Blueprint.LOFT)
		for f in floors:
			var y := Blueprint.LOFT * (f + 1) + 0.12
			for side in 4:
				for r: Array in [[-Blueprint._long(half, side), Blueprint._long(half, side)]]:
					if not Blueprint.holes(plan, side).any(func(h: Array) -> bool: return h[2] > y - 0.1):
						_b(out, 3, Blueprint._at(half, side, 0.0, y, 0.06), Blueprint._wide(side, Blueprint.THICK + 0.18, 0.12, r[1] - r[0]), colors[1], 0.9, 0.0, false, side)


## Walls with lit windows in them, somewhere up there. c: the middle, on the ground.
static func _room_up(out: Array, plan: Dictionary, c: Vector2, half: Vector2, low: float, top: float, colors: Array, rng: RandomNumberGenerator, windows: int, glass := 0.62) -> void:
	var m: Dictionary = plan.manner
	var rows := maxi(roundi((top - low) / clampf(m.tall * 1.3, 0.4, 0.9)), 2)
	var tall := (top - low) / rows
	var from_y := low + (top - low) * (1.0 - glass) * 0.55
	var to_y := from_y + (top - low) * glass
	for side in 4:
		var long := half.dot(Blueprint.along(side).abs())
		var step := long * 2.0 / maxi(windows, 1)
		var pane := minf(step * 0.52, 1.5)
		for row in rows:
			var y := low + tall * (row + 0.5)
			var cuts: Array[float] = [-long]
			if windows > 0 and y > from_y and y < to_y:
				for i in windows:
					var mid := -long + step * (i + 0.5)
					cuts.append(mid - pane * 0.5)
					cuts.append(mid + pane * 0.5)
			cuts.append(long)
			for i in range(0, cuts.size() - 1, 2):
				var n := maxi(roundi((cuts[i + 1] - cuts[i]) / clampf(m.wide * 1.3, 0.8, 2.4)), 1)
				for k in n:
					var t: float = lerpf(cuts[i], cuts[i + 1], (k + 0.5) / n)
					var p := c + Blueprint.out_of(side) * (half.dot(Blueprint.out_of(side).abs()) - 0.11) + Blueprint.along(side) * t
					_b(out, 5, Vector3(p.x, y, p.y), Blueprint._wide(side, 0.22, tall, (cuts[i + 1] - cuts[i]) / n), colors[0].lerp(colors[1], rng.randf() * 0.25 * m.mix), 0.7 + rng.randf_range(-0.05, 0.05) * m.mix, 0.0, true, HIGH + row)
		for i in windows:
			var mid := -long + step * (i + 0.5)
			var p := c + Blueprint.out_of(side) * (half.dot(Blueprint.out_of(side).abs()) - 0.2) + Blueprint.along(side) * mid
			var edge := c + Blueprint.out_of(side) * (half.dot(Blueprint.out_of(side).abs()) + 0.02) + Blueprint.along(side) * mid
			_b(out, 5, Vector3(p.x, (from_y + to_y) * 0.5, p.y), Blueprint._wide(side, 0.06, to_y - from_y, pane), Blueprint.GLOW, 0.95, 0.55, true, HIGH + 20)
			_b(out, 5, Vector3(p.x, (from_y + to_y) * 0.5, p.y), Blueprint._wide(side, 0.12, to_y - from_y, 0.06), colors[1], 0.7, 0.0, true, HIGH + 21)
			_b(out, 5, Vector3(edge.x, from_y - 0.03, edge.y), Blueprint._wide(side, 0.24, 0.1, pane + 0.2), colors[1], 0.95, 0.0, true, HIGH + 21)
			_b(out, 5, Vector3(edge.x, to_y + 0.05, edge.y), Blueprint._wide(side, 0.24, 0.12, pane + 0.2), colors[1], 0.95, 0.0, true, HIGH + 21)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_b(out, 5, Vector3(c.x + x * (half.x - 0.1), (low + top) * 0.5, c.y + z * (half.y - 0.1)), Vector3(0.34, top - low, 0.34), colors[1], 0.78, 0.0, true, HIGH)
	for side in 4: # an edge at the top
		var long := half.dot(Blueprint.along(side).abs())
		var p := c + Blueprint.out_of(side) * half.dot(Blueprint.out_of(side).abs())
		_b(out, 5, Vector3(p.x, top - 0.02, p.y), Blueprint._wide(side, 0.4, 0.16, long * 2.0 + 0.4), colors[1], 0.96, 0.0, true, HIGH + 22)


## A small house on the big one, with its own roof.
static func _stacked(out: Array, plan: Dictionary, d: Dictionary, half: Vector2, high: float, colors: Array, rng: RandomNumberGenerator) -> void:
	var h: Vector2 = half * float(d.size)
	var c: Vector2 = Vector2(d.at[0], d.at[1]) * (half - h) * (0.0 if plan.manner.roof in ["dome", "pagoda", "hip"] else 0.55)
	_room_up(out, plan, c, h, high + 0.18, high + d.up, colors, rng, clampi(roundi(maxf(h.x, h.y) / 0.95), 1, 4))
	var mine := []
	var roof: Dictionary = {"manner": plan.manner.duplicate(), "ridge": plan.get("ridge", 0), "sort": "house"}
	roof.manner.eaves = clampf(plan.manner.eaves, 0.2, 0.7)
	Blueprint._roof(mine, roof, h, high + d.up, colors, rng)
	for row: Array in mine:
		row[Blueprint.AT] += Vector3(c.x, 0, c.y)
		row[Blueprint.SIDE] += HIGH + 40
		out.append(row)
	# A low wall around the edge of the big one: that's the terrace.
	for side in 4:
		var long := Blueprint._long(half, side)
		var n := maxi(roundi(long * 2.0 / 1.3), 2)
		_b(out, 6, Blueprint._at(half, side, 0.0, high + 0.74), Blueprint._wide(side, 0.2, 0.1, long * 2.0 + 0.2), colors[1], 0.96, 0.0, true, side)
		for i in n + 1:
			_b(out, 6, Blueprint._at(half, side, lerpf(-long, long, float(i) / n), high + 0.44), Blueprint._wide(side, 0.16, 0.52, 0.18), colors[1], 0.8, 0.0, true, side)


## How high the roof gets above the walls, over a spot. For any roof.
static func _over(plan: Dictionary, half: Vector2, p: Vector2) -> float:
	var m: Dictionary = plan.manner
	if m.roof in ["gable", "barrel"]:
		return _slope(plan, half, p.y if int(plan.get("ridge", 0)) % 2 == 0 else p.x)
	var e: float = m.eaves if m.roof != "dome" else minf(m.eaves, 0.22)
	var span := minf(half.x, half.y)
	if m.roof in ["hip", "dome", "pagoda"]:
		return Blueprint._rise(m, clampf(minf(half.x + e - absf(p.x), half.y + e - absf(p.y)) / (span + e), 0.0, 1.0), 0.0) * clampf(span * m.steep, 0.6, 3.6)
	return 0.2 if m.roof in ["flat", "open"] else 0.6 * clampf((half.y if int(plan.get("ridge", 0)) % 2 == 0 else half.x) * m.steep, 0.6, 3.6)


## On one corner, higher than everything else.
static func _tower(out: Array, plan: Dictionary, d: Dictionary, half: Vector2, high: float, colors: Array, rng: RandomNumberGenerator) -> void:
	var r: float = d.size * 0.5
	var c := Vector2(d.at[0] * (half.x - r + 0.2), d.at[1] * (half.y - r + 0.2))
	# One sees it from the ground on: two faces of it stand out of the walls.
	for side in 4:
		var o := Blueprint.out_of(side)
		if o.dot(Vector2(d.at[0], d.at[1])) < 0.5:
			continue
		var a := Blueprint.along(side)
		var t := c.dot(a)
		var from := 0.0
		for h: Array in Blueprint.holes(plan, side) + Blueprint.windows(plan, side, half).map(func(g: Array) -> Array: return [g[0] - g[1], g[0] + g[1], g[3]]):
			if h[1] > t - r - 0.1 and h[0] < t + r + 0.1:
				from = maxf(from, h[2] + 0.25)
		if from > high - 0.6:
			from = high - 0.6
		var rows := maxi(roundi((high - from) / 0.62), 1)
		for i in rows:
			_b(out, 2, Blueprint._at(half, side, t, from + (high - from) * (i + 0.5) / rows, 0.13), Blueprint._wide(side, 0.26, (high - from) / rows, d.size - 0.02), colors[0].darkened(0.08 * (i % 2)).lerp(colors[1], 0.18), 0.72, 0.0, false, side)
		if from > 0.0: # something has to carry it
			for k in 3:
				_b(out, 2, Blueprint._at(half, side, t, from - 0.1 - k * 0.14, 0.12 - k * 0.03), Blueprint._wide(side, 0.24 - k * 0.06, 0.15, d.size - k * 0.3), colors[1], 0.9 - 0.06 * k, 0.0, false, side)
	# Plain up to where the roof ends beside it, and then a room with windows.
	var free := high + _over(plan, half, c - Vector2(d.at[0], d.at[1]) * r) + 0.15
	var top: float = maxf(high + d.up, free + 2.0)
	_room_up(out, plan, c, Vector2(r, r), high - 0.05, free, colors, rng, 0)
	_room_up(out, plan, c, Vector2(r, r), free, top, colors, rng, 1, 0.6)
	# Open under the roof, with a light in it.
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_b(out, 5, Vector3(c.x + x * (r - 0.16), top + 0.62, c.y + z * (r - 0.16)), Vector3(0.3, 1.24, 0.3), colors[1], 0.86, 0.0, true, HIGH + 24)
	_b(out, 5, Vector3(c.x, top + 0.08, c.y), Vector3(d.size - 0.1, 0.18, d.size - 0.1), colors[1], 0.7, 0.0, true, HIGH + 24)
	_b(out, 6, Vector3(c.x, top + 0.5, c.y), Vector3(0.5, 0.6, 0.5), Blueprint.GLOW, 1.0, 1.0, true, HIGH + 25)
	_b(out, 5, Vector3(c.x, top + 1.3, c.y), Vector3(d.size + 0.36, 0.16, d.size + 0.36), colors[1], 0.95, 0.0, true, HIGH + 26)
	var m: Dictionary = plan.manner
	if m.crown == "battlements" or m.roof in ["flat", "open"]:
		for side in 4:
			for i in 3:
				var p := c + Blueprint.out_of(side) * (r + 0.02) + Blueprint.along(side) * (i - 1) * (r * 0.86)
				_b(out, 6, Vector3(p.x, top + 1.6, p.y), Blueprint._wide(side, 0.26, 0.46, r * 0.5), colors[0], 0.84, 0.0, true, HIGH + 27)
	else:
		var tall := clampf(d.size * (0.7 + m.steep), 1.6, 4.6)
		var n := 9
		for k in n:
			var t := (k + 0.5) / n
			var wide: float = (d.size + 0.5) * (sqrt(1.0 - t * t) if m.roof in ["dome", "barrel"] else (pow(1.0 - t, 1.6) if m.roof == "pagoda" else 1.0 - t)) + 0.1
			_b(out, 5, Vector3(c.x, top + 1.38 + tall * t, c.y), Vector3(wide, tall / n + 0.01, wide), colors[2], 0.62 + 0.035 * k, 0.0, true, HIGH + 27 + k)
		_b(out, 6, Vector3(c.x, top + 1.38 + tall + 0.35, c.y), Vector3(0.09, 0.8, 0.09), colors[1], 0.95, 0.0, true, HIGH + 38)
		_b(out, 6, Vector3(c.x, top + 1.38 + tall + 0.8, c.y), Vector3(0.24, 0.24, 0.24), colors[3], 1.0, 0.3, true, HIGH + 39)


## A pointed piece of wall over the door, with its own little roof and one round window.
static func _gable(out: Array, plan: Dictionary, d: Dictionary, half: Vector2, high: float, colors: Array) -> void:
	var side := _door_side(plan)
	var long := Blueprint._long(half, side)
	var wide: float = minf(d.size, long * 2.0)
	var t := clampf(_door_at(plan), -long + wide * 0.5, long - wide * 0.5)
	var n := maxi(roundi(d.up / 0.3), 5)
	var deep := minf(half.dot(Blueprint.out_of(side).abs()) * 0.9, 2.6)
	var eye: float = d.up * 0.36
	var hole := clampf(wide * 0.11, 0.3, 0.62)
	var front := maxf(0.12, minf(plan.manner.eaves, 0.6) + 0.06) if not plan.manner.roof in ["flat", "open"] else 0.12 # it stands before the roof, not in it
	for i in n:
		var up := (i + 0.5) / n
		var w := wide * (1.0 - up)
		var y: float = high + d.up * up
		var cut := sqrt(maxf(hole * hole - pow(y - high - eye, 2.0), 0.0))
		if cut > 0.05:
			for s: float in [-1.0, 1.0]:
				var piece := w * 0.5 - cut
				if piece > 0.05:
					_b(out, 5, Blueprint._at(half, side, t + s * (cut + piece * 0.5), y, front), Blueprint._wide(side, Blueprint.THICK, d.up / n + 0.01, piece), colors[0].lerp(colors[1], 0.12), 0.74, 0.0, true, HIGH + i)
		elif w > 0.1:
			_b(out, 5, Blueprint._at(half, side, t, y, front), Blueprint._wide(side, Blueprint.THICK, d.up / n + 0.01, w), colors[0].lerp(colors[1], 0.12), 0.74, 0.0, true, HIGH + i)
		for s: float in [-1.0, 1.0]: # the two slopes of its roof
			var step := wide * 0.5 / n + 0.14
			_b(out, 5, Blueprint._at(half, side, t + s * (w * 0.5 + 0.06), y + 0.12, front + 0.18 - deep * 0.5), Blueprint._wide(side, deep, d.up / n + 0.12, step), colors[2], 0.64 + 0.2 * up, 0.0, true, HIGH + 20 + i)
	_b(out, 5, Blueprint._at(half, side, t, high + eye, front - 0.08), Blueprint._wide(side, 0.06, hole * 2.0, hole * 2.0), Blueprint.GLOW, 0.95, 0.6, true, HIGH + 18)
	_b(out, 5, Blueprint._at(half, side, t, high + eye, front - 0.04), Blueprint._wide(side, 0.08, hole * 2.0, 0.06), colors[1], 0.8, 0.0, true, HIGH + 19)
	_b(out, 5, Blueprint._at(half, side, t, high + eye, front - 0.04), Blueprint._wide(side, 0.08, 0.06, hole * 2.0), colors[1], 0.8, 0.0, true, HIGH + 19)
	_b(out, 5, Blueprint._at(half, side, t, high + 0.04, front * 0.5 + 0.12), Blueprint._wide(side, Blueprint.THICK + front + 0.2, 0.18, wide + 0.3), colors[1], 0.97, 0.0, true, HIGH + 19)
	_b(out, 6, Blueprint._at(half, side, t, high + d.up + 0.36, front + 0.1), Vector3(0.2, 0.6, 0.2), colors[3], 0.95, 0.0, true, HIGH + 40)


static func _door_high(plan: Dictionary) -> float:
	return minf(2.75, plan.manner.high - 0.2)


static func _portal(out: Array, plan: Dictionary, half: Vector2, high: float, colors: Array) -> void:
	var side := _door_side(plan)
	var t := _door_at(plan)
	var y := _door_high(plan) + 0.24
	var far := Blueprint.DOOR * 0.5 + 0.86
	for s: float in [-1.0, 1.0]:
		if absf(t + s * far) > Blueprint._long(half, side) + 0.1:
			continue
		_b(out, 3, Blueprint._at(half, side, t + s * far, 0.22, 0.32), Blueprint._wide(side, 0.72, 0.44, 0.66), colors[1].darkened(0.2), 0.66, 0.0, false, side)
		_b(out, 3, Blueprint._at(half, side, t + s * far, y * 0.5 + 0.2, 0.3), Blueprint._wide(side, 0.5, y - 0.44, 0.42), colors[1], 0.86, 0.0, false, side)
		_b(out, 3, Blueprint._at(half, side, t + s * far, y - 0.08, 0.32), Blueprint._wide(side, 0.66, 0.18, 0.62), colors[1], 0.98, 0.0, false, side)
	_b(out, 3, Blueprint._at(half, side, t, y + 0.13, 0.3), Blueprint._wide(side, 0.64, 0.26, far * 2.0 + 0.6), colors[1], 0.9, 0.0, false, side)
	_b(out, 3, Blueprint._at(half, side, t, y + 0.32, 0.34), Blueprint._wide(side, 0.86, 0.12, far * 2.0 + 0.9), colors[1], 1.0, 0.0, false, side)
	if plan.has("figure"): # somebody stands up there already
		return
	var round_top: bool = plan.manner.opening in ["arch", "round"]
	for i in 6:
		var up := (i + 0.5) / 6.0
		var w := (far * 2.0 + 0.5) * (sqrt(1.0 - up * up) if round_top else 1.0 - up)
		_b(out, 3, Blueprint._at(half, side, t, y + 0.38 + 1.15 * up, 0.24), Blueprint._wide(side, 0.4, 0.2, w), colors[1] if i % 2 == 0 else colors[0].lerp(colors[1], 0.5), 0.86, 0.0, true, side)
	_b(out, 6, Blueprint._at(half, side, t, y + 0.78, 0.46), Blueprint._wide(side, 0.08, 0.46, 0.46), colors[3], 1.0, 0.35, true, side)


static func _canopy(out: Array, plan: Dictionary, half: Vector2, colors: Array) -> void:
	var side := _door_side(plan)
	var t := _door_at(plan)
	var y := _door_high(plan) + 0.36
	_b(out, 6, Blueprint._at(half, side, t, y, 0.7), Blueprint._wide(side, 1.2, 0.12, Blueprint.DOOR + 1.0), colors[2], 0.78, 0.0, false, side)
	_b(out, 6, Blueprint._at(half, side, t, y + 0.03, 1.32), Blueprint._wide(side, 0.1, 0.2, Blueprint.DOOR + 1.1), colors[1], 0.98, 0.0, false, side)
	_b(out, 6, Blueprint._at(half, side, t, y - 0.09, 0.7), Blueprint._wide(side, 0.08, 0.05, Blueprint.DOOR), Blueprint.GLOW, 1.0, 0.8, false, side)
	for s: float in [-1.0, 1.0]:
		for k in 3:
			_b(out, 6, Blueprint._at(half, side, t + s * (Blueprint.DOOR * 0.5 + 0.36), y - 0.16 - k * 0.2, 0.62 - k * 0.2), Blueprint._wide(side, 0.24, 0.22, 0.13), colors[1], 0.85, 0.0, false, side)


## A window that leans out, on three steps of stone.
static func _oriel(out: Array, plan: Dictionary, d: Dictionary, half: Vector2, high: float, colors: Array) -> void:
	var side: int = d.oriel
	var tall := 1.75
	var low := Blueprint.LOFT + 0.5 if _upstairs(plan) else high - 1.5
	if side == _door_side(plan):
		low = maxf(low, _door_high(plan) + 0.75)
	elif not _upstairs(plan):
		low = 1.35
	if low + tall > high + 1.0:
		tall = maxf(high + 1.0 - low, 1.2)
	var wide := 2.0
	var t := 0.0
	if side == _door_side(plan):
		t = clampf(_door_at(plan), -Blueprint._long(half, side) + 1.4, Blueprint._long(half, side) - 1.4)
	else: # around a window, if there is one
		for g: Array in Blueprint.windows(plan, side, half):
			if absf(g[0]) < absf(t) or t == 0.0:
				t = g[0]
	for k in 3:
		_b(out, 6, Blueprint._at(half, side, t, low - 0.12 - k * 0.2, 0.42 - k * 0.12), Blueprint._wide(side, 0.72 - k * 0.22, 0.21, wide - 0.1 - k * 0.34), colors[1], 0.92 - 0.07 * k, 0.0, false, side)
	_b(out, 6, Blueprint._at(half, side, t, low + 0.2, 0.46), Blueprint._wide(side, 0.78, 0.42, wide), colors[0].lerp(colors[1], 0.3), 0.76, 0.0, false, side)
	_b(out, 6, Blueprint._at(half, side, t, low + 0.42 + (tall - 0.5) * 0.5, 0.44), Blueprint._wide(side, 0.64, tall - 0.5, wide - 0.16), Blueprint.GLOW, 0.92, 0.5, false, side)
	for s: float in [-1.0, -0.34, 0.34, 1.0]:
		_b(out, 6, Blueprint._at(half, side, t + s * (wide * 0.5 - 0.06), low + 0.42 + (tall - 0.5) * 0.5, 0.48), Blueprint._wide(side, 0.72, tall - 0.5, 0.11), colors[1], 0.84, 0.0, false, side)
	_b(out, 6, Blueprint._at(half, side, t, low + tall, 0.48), Blueprint._wide(side, 0.9, 0.16, wide + 0.24), colors[1], 0.98, 0.0, false, side)
	for k in 3:
		_b(out, 6, Blueprint._at(half, side, t, low + tall + 0.17 + k * 0.17, 0.42 - k * 0.12), Blueprint._wide(side, 0.8 - k * 0.24, 0.18, wide + 0.1 - k * 0.5), colors[2], 0.7 + 0.06 * k, 0.0, false, side)


static func _balcony(out: Array, plan: Dictionary, half: Vector2, high: float, colors: Array) -> void:
	var d: Dictionary = plan.front
	var side := (_door_side(plan) + 1) % 4 if d.oriel == _door_side(plan) or d.door == "portal" else _door_side(plan)
	if d.oriel == side:
		side = (side + 2) % 4
	var y := Blueprint.LOFT + 0.06
	if y + 1.0 > high:
		return
	var t := clampf(_door_at(plan) if side == _door_side(plan) else 0.0, -Blueprint._long(half, side) + 1.7, Blueprint._long(half, side) - 1.7)
	if side == _door_side(plan):
		y = maxf(y, _door_high(plan) + 0.6)
	_b(out, 6, Blueprint._at(half, side, t, y, 0.6), Blueprint._wide(side, 1.1, 0.14, 3.0), colors[1], 0.86, 0.0, false, side)
	for s: float in [-1.0, 1.0]:
		for k in 2:
			_b(out, 6, Blueprint._at(half, side, t + s * 1.1, y - 0.17 - k * 0.2, 0.5 - k * 0.2), Blueprint._wide(side, 0.6 - k * 0.3, 0.2, 0.16), colors[1], 0.8, 0.0, false, side)
		_b(out, 6, Blueprint._at(half, side, t + s * 1.46, y + 0.8, 0.62), Blueprint._wide(side, 1.0, 0.08, 0.08), colors[1], 0.95, 0.0, false, side)
	_b(out, 6, Blueprint._at(half, side, t, y + 0.8, 1.1), Blueprint._wide(side, 0.1, 0.09, 3.0), colors[1], 0.97, 0.0, false, side)
	for i in 9:
		_b(out, 6, Blueprint._at(half, side, t + (i - 4) * 0.36, y + 0.42, 1.1), Blueprint._wide(side, 0.06, 0.7, 0.06), colors[1], 0.82, 0.0, false, side)
	_b(out, 6, Blueprint._at(half, side, t, y + 0.2, 0.98), Blueprint._wide(side, 0.24, 0.22, 2.4), colors[2], 0.6, 0.0, false, side) # and something grows there
	for i in 6:
		_b(out, 6, Blueprint._at(half, side, t + (i - 2.5) * 0.38, y + 0.42, 0.98), Vector3(0.26, 0.26 + 0.1 * (i % 2), 0.26), Color("6f9a72").lerp(colors[3], 0.6 if i % 2 == 1 else 0.05), 0.86, 0.0, false, side)


## How high the roof is over a spot, for roofs that slope to two sides.
static func _slope(plan: Dictionary, half: Vector2, p: float) -> float:
	var m: Dictionary = plan.manner
	var ridge := int(plan.get("ridge", 0)) % 2
	var span: float = half.y if ridge == 0 else half.x
	var e: float = m.eaves if m.roof != "barrel" else minf(m.eaves, 0.22)
	return Blueprint._rise(m, clampf(1.0 - absf(p) / (span + e), 0.0, 1.0), 0.0) * clampf(span * m.steep, 0.6, 3.6)


static func _dormers(out: Array, plan: Dictionary, d: Dictionary, half: Vector2, high: float, colors: Array) -> void:
	if not plan.manner.roof in ["gable", "barrel"]:
		return
	var ridge := int(plan.get("ridge", 0)) % 2
	var span: float = half.y if ridge == 0 else half.x
	var long: float = half.x if ridge == 0 else half.y
	if clampf(span * plan.manner.steep, 0.6, 3.6) < 1.1:
		return
	for s: float in [-1.0, 1.0]:
		var o := Vector2(0, s) if ridge == 0 else Vector2(s, 0)
		var side := [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)].find(o)
		for i in d.dormers:
			var q: float = ((i + 0.5) / d.dormers - 0.5) * 2.0 * long * 0.86
			if d.mass == "gable" and side == _door_side(plan) and absf(q * (1.0 if true else 0.0) - (_door_at(plan) * _sign(side))) < d.size * 0.5 + 0.7:
				continue
			var p := span * 0.66
			var foot := high + _slope(plan, half, p) - 0.1
			var c := o * (p + 0.1) + (Vector2(q, 0) if ridge == 0 else Vector2(0, q))
			var back := Vector3(o.x, 0, o.y) * -0.5
			var mid := Vector3(c.x, foot + 0.5, c.y)
			_b(out, 5, mid + back, Blueprint._wide(side, 1.3, 1.1, 1.24), colors[0].lerp(colors[1], 0.35), 0.76, 0.0, true, HIGH + i)
			_b(out, 5, mid - back * 0.34 + Vector3(0, 0.02, 0), Blueprint._wide(side, 0.08, 0.74, 0.8), Blueprint.GLOW, 0.95, 0.6, true, HIGH + 10 + i)
			_b(out, 5, mid - back * 0.42 + Vector3(0, 0.02, 0), Blueprint._wide(side, 0.06, 0.74, 0.07), colors[1], 0.8, 0.0, true, HIGH + 11 + i)
			_b(out, 5, mid - back * 0.42 + Vector3(0, -0.4, 0), Blueprint._wide(side, 0.14, 0.09, 1.0), colors[1], 0.96, 0.0, true, HIGH + 11 + i)
			for k in 4:
				_b(out, 5, mid + back * 0.86 + Vector3(0, 0.62 + k * 0.17, 0), Blueprint._wide(side, 1.66, 0.18, 1.66 - k * 0.42), colors[2], 0.68 + 0.05 * k, 0.0, true, HIGH + 12 + i)


static func _sign(side: int) -> float:
	var a := Blueprint.along(side)
	return a.x + a.y


static func _lantern(out: Array, plan: Dictionary, half: Vector2, high: float, colors: Array) -> void:
	var m: Dictionary = plan.manner
	var rings: bool = m.roof in ["hip", "dome", "pagoda"]
	var span := minf(half.x, half.y) if rings else (half.y if int(plan.get("ridge", 0)) % 2 == 0 else half.x)
	var y := high + (0.0 if not m.roof in ["gable", "barrel", "hip", "dome", "pagoda"] else clampf(span * m.steep, 0.6, 3.6))
	_b(out, 6, Vector3(0, y + 0.16, 0), Vector3(1.5, 0.5, 1.5), colors[1], 0.8, 0.0, true, HIGH + 30)
	_b(out, 6, Vector3(0, y + 0.85, 0), Vector3(0.9, 0.9, 0.9), Blueprint.GLOW, 1.0, 0.85, true, HIGH + 31)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_b(out, 6, Vector3(x * 0.52, y + 0.85, z * 0.52), Vector3(0.18, 0.94, 0.18), colors[1], 0.86, 0.0, true, HIGH + 31)
	for k in 5:
		_b(out, 6, Vector3(0, y + 1.38 + k * 0.2, 0), Vector3(1.6 - k * 0.34, 0.21, 1.6 - k * 0.34), colors[2], 0.68 + 0.05 * k, 0.0, true, HIGH + 32 + k)
	_b(out, 6, Vector3(0, y + 2.6, 0), Vector3(0.08, 0.7, 0.08), colors[1], 0.95, 0.0, true, HIGH + 38)


static func _chimney(out: Array, plan: Dictionary, d: Dictionary, half: Vector2, high: float, colors: Array) -> void:
	var c := Vector2(-d.at[0] * half.x * 0.56, -d.at[1] * half.y * 0.5) # opposite of whatever is heavy
	var top := high + 1.3
	if plan.manner.roof in ["gable", "barrel", "hip", "pagoda", "dome"]:
		top = high + maxf(_slope(plan, half, c.y if int(plan.get("ridge", 0)) % 2 == 0 else c.x), 0.4) + 1.3
	var n := maxi(roundi((top - high) / 0.42), 2)
	for k in n:
		_b(out, 6, Vector3(c.x, high + (top - high) * (k + 0.5) / n, c.y), Vector3(0.74, (top - high) / n + 0.01, 0.62), colors[0].darkened(0.06 + 0.08 * (k % 2)), 0.7, 0.0, true, HIGH + k)
	_b(out, 6, Vector3(c.x, top + 0.07, c.y), Vector3(0.94, 0.15, 0.82), colors[1], 0.95, 0.0, true, HIGH + 12)
	_b(out, 6, Vector3(c.x, top + 0.2, c.y), Vector3(0.4, 0.16, 0.3), colors[1].darkened(0.5), 0.4, 0.0, true, HIGH + 13)
