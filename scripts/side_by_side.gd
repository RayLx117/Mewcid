class_name SideBySide
extends RefCounted
## What goes on between the ones who use the computer: a page one of them shows to another, who was quicker with
## the puzzle of the day, and pages that all three know.

signal shown(to: String)

const NAMES := ["you", "cat", "raccoon"]
const WAITING := 6            # how many pages can wait for one of them
const KNOWN := 60

var pages: Array[Dictionary] = []      # {"address", "title", "by", "to"}, waiting to be looked at
var ours := {}                         # pages all three have been to: key -> {"address", "title"}
var been := {}                         # key -> {who: true}, lately
var today := {}                        # puzzles: key -> {who: rows it took, 0 for not solved}
var _day := -1
var _world: World


func _init(world: World) -> void:
	_world = world
	world.web.you_see.connect(you_see)


func _mind(who: String) -> CatMind:
	for m in _world.minds():
		if m.whose == who:
			return m
	return null


# --- "Look at this" -------------------------------------------------------------------------

## Somebody wants somebody else to see this page. False if that isn't possible.
func show(address: String, title: String, by: String, to: String) -> bool:
	if by == to or not _world.web.may_go(address) or (to != "you" and _mind(to) == null):
		return false
	var key := Surfing.page_key(address)
	for p in pages:
		if p.to == to and Surfing.page_key(p.address) == key:
			return false
	pages.append({"address": address, "title": Shelf._named(title, address), "by": by, "to": to})
	var waiting := waiting_for(to)
	if waiting.size() > WAITING:
		pages.erase(waiting[0])
	shown.emit(to)
	return true


func waiting_for(who: String) -> Array[Dictionary]:
	return pages.filter(func(p: Dictionary) -> bool: return p.to == who)


## The next page somebody wants it to see, or {}.
func take_for(who: String) -> Dictionary:
	for p in waiting_for(who):
		pages.erase(p)
		if _world.web.may_go(p.address): # you may have signed in there since
			return p
	return {}


## You show what is on your screen to whoever lives here. Returns how many of them will hear of it.
func you_show(address: String, title: String) -> int:
	var many := 0
	for m in _world.minds():
		many += int(show(address, title, "you", m.whose))
	return many


## It liked this so much that somebody has to see it. Only those who sit there right now.
func tell_the_others(mind: CatMind, address: String, title: String, liking: float) -> void:
	var f := mind.feelings
	for w in _world.web.pages():
		if w.in_use == "" or w.in_use == mind.whose:
			continue
		var to := w.in_use
		var close: float = f.you.warmth + 0.5 * f.you.trust - f.you.hurt if to == "you" else f.them.liking - f.them.hurt
		if mind._rng.randf() > 0.25 + 0.5 * close + 0.3 * f.who.open + 1.5 * (liking - 0.75) or not mind.senses.ready_for("look at this", 150.0):
			continue
		if show(address, title, mind.whose, to):
			f.feel("it showed %s a page" % ("you" if to == "you" else f.their_name()), {"company": 0.1, "interest": 0.05},
					("I sent you \"%s\". It's at your screen. You don't have to say anything." if to == "you" else "I pushed \"%s\" over to the next screen." ).replace("%s", title))
			f.say("look at this!|hey, come and look at this!", "curious", 0.7)
			return


## Somebody looked at what it was shown. The one who showed it hears about it.
func was_seen(p: Dictionary, liking: float) -> void:
	var from := _mind(p.by)
	if from == null:
		return
	var f := from.feelings
	if p.to == "you":
		f.feel("you looked at what it showed you", {"joy": 0.12, "company": 0.15, "you.warmth": 0.02, "you.trust": 0.01}, "You looked at \"%s\". I saw it on your screen.".replace("%s", p.title))
	elif liking > 0.5:
		f.feel("%s liked what it showed" % f.their_name(), {"joy": 0.1, "company": 0.12, "them.liking": 0.03})
	else:
		f.feel("%s didn't care for what it showed" % f.their_name(), {"calm": -0.04})


# --- What you look at ------------------------------------------------------------------------

## A page of yours that isn't private (see web.gd).
func you_see(page: Page, is_new: bool) -> void:
	var rows := page.letter_rows()
	if not rows.is_empty():
		var tried := done_rows(rows)
		var won := is_won(tried)
		if won or (not tried.is_empty() and tried.size() == rows.size()):
			puzzle_done("you", page.address, Surfing.short_title(page.title), tried.size() if won else 0)
	if not is_new:
		return
	for p in waiting_for("you"):
		if Surfing.page_key(p.address) == Surfing.page_key(page.address):
			pages.erase(p)
			was_seen(p, 1.0)
			shown.emit("you")
	was_at("you", page.address, page.title)
	for m in _world.minds():
		m._with_you.you_read(page)


# --- The same puzzle -------------------------------------------------------------------------

## The rows somebody has filled in: [word, marks].
static func done_rows(rows: Array) -> Array:
	return rows.filter(func(r: Array) -> bool: return r[3] and r[0].length() == r[2]).map(func(r: Array) -> Array: return [r[0], r[1]])


static func is_won(rows: Array) -> bool:
	return not rows.is_empty() and Array(rows[-1][1]).all(func(m: int) -> bool: return m == Guesser.RIGHT)


## Another one with the same puzzle in front of it, further than this many rows: [who, its rows], or [].
func others_rows(who: String, address: String, beyond: int) -> Array:
	for w in _world.web.pages():
		if w.in_use == "" or w.in_use == who or w.seen == null or Surfing.page_key(w.seen.address) != Surfing.page_key(address):
			continue
		var rows := done_rows(w.seen.letter_rows())
		if rows.size() > beyond:
			return [w.in_use, rows]
	return []


## tries: 0 if it didn't work out. Everyone who did the same one today compares.
func puzzle_done(who: String, address: String, name: String, tries: int) -> void:
	if _day != _world.days.today:
		_day = _world.days.today
		today = {}
	var key := Surfing.page_key(address)
	var done: Dictionary = today.get_or_add(key, {})
	if done.has(who):
		return
	for other: String in done:
		_compare(who, tries, other, done[other], name)
		_compare(other, done[other], who, tries, name)
	done[who] = tries


func _compare(who: String, mine: int, other: String, theirs: int, name: String) -> void:
	var m := _mind(who)
	if m == null:
		return
	var f := m.feelings
	var is_you := other == "you"
	var they: String = "you" if is_you else f.their_name()
	var a := mine if mine > 0 else 99
	var b := theirs if theirs > 0 else 99
	if mine == 0 and theirs == 0:
		f.feel("neither got the puzzle", {"company": 0.12, "calm": 0.05}, "%s didn't get %s either. So it was the puzzle." % [Senses._first(they), name])
	elif a == b:
		f.feel("it was as quick as %s at the puzzle" % they, {"company": 0.12, "joy": 0.06}, "%s needed as many rows as I did. We have the same head today." % Senses._first(they))
	elif a < b:
		f.feel("it was quicker than %s at the puzzle" % they, {"pride": 0.18, "joy": 0.08},
				("I got %s in %d. %s didn't get it. I didn't say anything." % [name, mine, Senses._first(they)]) if theirs == 0 else ("I got %s in %d. %s needed %d. I only mention it." % [name, mine, Senses._first(they), theirs]))
		f.say("i was faster!|i only needed %d rows!".replace("%d", str(mine)), "proud", 0.6)
	else:
		var sore: bool = f.who.kind < 0.1
		var changes := {"pride": -0.12, "interest": 0.08}
		changes["you.curiosity" if is_you else "them.rivalry"] = 0.06 if sore else 0.02
		f.feel("%s was quicker at the puzzle" % they, changes, "%s got %s in %d. I'll count the letters better tomorrow." % [Senses._first(they), name, theirs])


# --- What all three know ----------------------------------------------------------------------

func was_at(who: String, address: String, title: String) -> void:
	var key := Surfing.page_key(address)
	if ours.has(key) or not NAMES.has(who) or Web.is_search(Page.host_of(address)) or not _world.web.may_go(address):
		return
	var there: Dictionary = been.get_or_add(key, {})
	there[who] = true
	if been.size() > KNOWN * 4:
		been.erase(been.keys()[0])
	if there.size() < NAMES.size():
		return
	been.erase(key)
	if ours.size() >= KNOWN:
		ours.erase(ours.keys()[0])
	title = Shelf._named(title, address)
	ours[key] = {"address": address, "title": title}
	var name := Surfing.short_title(title)
	for m in _world.minds():
		var f := m.feelings
		f.feel("all three know a page", {"company": 0.2, "joy": 0.08, "you.warmth": 0.01, "them.liking": 0.02},
				"You know \"%s\", {them} knows \"%s\", and I know it. That makes it ours.".replace("{them}", f.their_name()).replace("%s", name))
		if Cards.can_make(name.to_lower()):
			var s := f._meet(name.to_lower())
			s.interest = minf(s.interest + 0.3, 1.0)


# --- Saving -----------------------------------------------------------------------------------

func to_data() -> Dictionary:
	return {"ours": ours.values().duplicate(true), "been": been.duplicate(true), "pages": pages.duplicate(true), "day": _day, "today": today.duplicate(true)}


func from_data(d: Variant) -> void:
	ours = {}
	been = {}
	pages = []
	today = {}
	if not d is Dictionary:
		return
	for p: Variant in _array(d.get("ours")).slice(0, KNOWN):
		if p is Dictionary and p.get("address") is String and p.get("title") is String and p.address.length() <= 1000:
			ours[Surfing.page_key(p.address)] = {"address": p.address, "title": p.title.left(80)}
	for p: Variant in _array(d.get("pages")).slice(0, WAITING * 3):
		if p is Dictionary and ["address", "title", "by", "to"].all(func(k: String) -> bool: return p.get(k) is String) and NAMES.has(p.by) and NAMES.has(p.to) and p.address.length() <= 1000:
			pages.append({"address": p.address, "title": p.title.left(80), "by": p.by, "to": p.to})
	_people(d.get("been"), been, func(_v: Variant) -> Variant: return true)
	_day = int(d.day) if d.get("day") is float else -1
	_people(d.get("today"), today, func(v: Variant) -> Variant: return clampi(int(v), 0, 20) if v is float else 0)


static func _array(v: Variant) -> Array:
	return v if v is Array else []


static func _people(from: Variant, into: Dictionary, clean: Callable) -> void:
	if not from is Dictionary:
		return
	for key: String in from.keys().slice(0, KNOWN * 4):
		if from[key] is Dictionary and key.length() <= 1000:
			into[key] = {}
			for who: String in NAMES:
				if from[key].has(who):
					into[key][who] = clean.call(from[key][who])
