class_name Tabs
extends RefCounted
## What each of the three has open in the browser. A tab here is only a note: which page, how far down, how far into the film. The
## page itself is loaded when somebody turns to it. So a tab left open costs nothing, and is still there tomorrow.

signal changed(who: String)

const MOST := {"you": 14}
const THEIR_MOST := 6

var open := {}                  # who -> [{"address", "title", "at": when it was last looked at, "down", "past": seconds into a film, "left", "for": what it was about,
                                # "later": it wants to come back to it, "before": where that tab was before, "here": how many of those the browser knows itself}]
var at := {}                    # who -> which one is in front


static func most(who: String) -> int:
	return MOST.get(who, THEIR_MOST)


static func tab(address: String, title := "", about := "") -> Dictionary:
	return {"address": address, "title": title, "at": Time.get_unix_time_from_system(), "down": 0.0, "past": 0.0, "left": 0.0, "for": about, "later": false, "before": [], "here": 0}


func of(who: String) -> Array:
	if not open.has(who):
		open[who] = []
	return open[who]


func now(who: String) -> Dictionary:
	var all := of(who)
	return all[clampi(at.get(who, 0), 0, all.size() - 1)] if not all.is_empty() else {}


## Which one that is, or -1.
func place_of(who: String, one: Dictionary) -> int:
	var all := of(who)
	for i in all.size():
		if is_same(all[i], one):
			return i
	return -1


func find(who: String, address: String) -> int:
	var key := Surfing.page_key(address)
	var all := of(who)
	for i in all.size():
		if Surfing.page_key(all[i].address) == key:
			return i
	return -1


## One more, right beside the one in front. When there are too many, the one nobody has looked at for longest goes.
func add(who: String, address: String, title := "", about := "") -> int:
	var all := of(who)
	var front := now(who)
	if all.size() >= most(who):
		var old := -1
		for i in all.size():
			if not is_same(all[i], front) and (old < 0 or all[i].at < all[old].at):
				old = i
		all.remove_at(old)
	at[who] = maxi(place_of(who, front), 0)
	var i := mini(at[who] + 1, all.size())
	all.insert(i, tab(address, title, about))
	changed.emit(who)
	return i


func turn_to(who: String, i: int) -> void:
	at[who] = clampi(i, 0, maxi(of(who).size() - 1, 0))
	changed.emit(who)


## Returns whether it was the one in front.
func drop(who: String, i: int) -> bool:
	var all := of(who)
	if i < 0 or i >= all.size():
		return false
	var front: int = clampi(at.get(who, 0), 0, all.size() - 1)
	all.remove_at(i)
	at[who] = clampi(front - 1 if i < front or front >= all.size() else front, 0, maxi(all.size() - 1, 0))
	changed.emit(who)
	return i == front


## A page of a search engine, or one with nothing in it.
static func is_empty(one: Dictionary) -> bool:
	return not str(one.get("address", "")).begins_with("http") or Web.is_search(Page.host_of(one.address))


## It stopped in the middle of a film.
static func is_halfway(one: Dictionary) -> bool:
	return one.past > 8.0 and one.left > 12.0


## Where to go to be back at the same spot.
static func address_of(one: Dictionary) -> String:
	var to: String = one.address
	if not is_halfway(one):
		return to
	if Channels.film_id(to).begins_with("yt:"):
		to = without_time(to)
		return "%s%st=%ds" % [to, "&" if to.contains("?") else "?", int(one.past)]
	if Page.host_of(to) == "vimeo.com":
		return "%s#t=%ds" % [to.get_slice("#", 0), int(one.past)]
	return to


static func without_time(address: String) -> String:
	if not address.contains("t="):
		return address
	address = RegEx.create_from_string("&(?:t|start)=\\d+s?(?=&|#|$)").sub(address, "", true)
	address = RegEx.create_from_string("\\?(?:t|start)=\\d+s?(?=#|$)").sub(address, "")
	return RegEx.create_from_string("\\?(?:t|start)=\\d+s?&").sub(address, "?")


# --- Saving --------------------------------------------------------------------------------

## may_keep: func(who, address). What you do in private isn't written down.
func to_data(may_keep: Callable) -> Dictionary:
	var out := {}
	for who: String in ["you", "cat", "raccoon"]: # and not what the talks ask under the table
		out[who] = of(who).filter(func(t: Dictionary) -> bool: return not is_empty(t) and may_keep.call(who, t.address)).map(func(t: Dictionary) -> Dictionary:
			return {"address": t.address, "title": t.title, "at": t.at, "down": t.down, "past": t.past, "left": t.left, "for": t["for"], "later": t.later})
	return out


func from_data(d: Variant) -> void:
	open = {}
	at = {}
	if not d is Dictionary:
		return
	for who: String in ["you", "cat", "raccoon"]:
		for t: Variant in d.get(who) if d.get(who) is Array else []:
			if t is Dictionary and t.get("address") is String and t.address.begins_with("https://") and t.address.length() < 1400 and t.get("title") is String and t.get("for") is String and of(who).size() < most(who) \
					and ["at", "down", "past", "left"].all(func(k: String) -> bool: return (t.get(k) is float or t.get(k) is int) and is_finite(t[k]) and t[k] >= 0.0):
				var one := tab(t.address, t.title.left(120), t["for"].left(60))
				one.merge({"at": float(t.at), "down": minf(t.down, 1e6), "past": minf(t.past, 86400.0), "left": minf(t.left, 86400.0), "later": t.get("later") == true}, true)
				of(who).append(one)
