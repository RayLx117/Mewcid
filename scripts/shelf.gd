class_name Shelf
extends RefCounted
## What the browser remembers for all three: pages somebody kept, and where everyone has been lately.
## A page one of them kept is something the others may stumble on.
##
## Pages where somebody signs in or keeps private things are never written down as visited. You can keep one, but
## no animal is ever shown it.

signal changed

const KEPT := 300
const LATELY := 120

var kept: Array[Dictionary] = []       # {"address", "title", "by", "at", "seen": {who: how much they liked it}}, the newest first
var lately: Array[Dictionary] = []     # {"address", "title", "by", "at"}, the newest first


func find(address: String) -> Dictionary:
	var key := Surfing.page_key(address)
	for m in kept:
		if Surfing.page_key(m.address) == key:
			return m
	return {}


func keep(address: String, title: String, who: String) -> bool:
	if not address.begins_with("http") or address.length() > 1000 or not find(address).is_empty():
		return false
	kept.push_front({"address": address, "title": _named(title, address), "by": who, "at": Time.get_unix_time_from_system(), "seen": {}})
	if kept.size() > KEPT: # yours stay the longest
		for i in range(kept.size() - 1, -1, -1):
			if kept[i].by != "you" or i == 0:
				kept.remove_at(i)
				break
	changed.emit()
	return true


func drop(address: String) -> void:
	kept.erase(find(address))
	changed.emit()


func was_at(address: String, title: String, who: String) -> void:
	if not address.begins_with("http") or address.length() > 1000:
		return
	var key := Surfing.page_key(address)
	lately = lately.filter(func(v: Dictionary) -> bool: return v.by != who or Surfing.page_key(v.address) != key)
	lately.push_front({"address": address, "title": _named(title, address), "by": who, "at": Time.get_unix_time_from_system()})
	if lately.size() > LATELY:
		lately.resize(LATELY)
	changed.emit()


func forget_lately() -> void:
	lately = []
	changed.emit()


## Somebody read a page that was kept.
func liked(address: String, who: String, how_much: float) -> void:
	var m := find(address)
	if not m.is_empty():
		m.seen[who] = snappedf(how_much, 0.01)
		changed.emit()


## What the others kept or looked at, for one who is looking for something to read: [address, how much it pulls, whose, was it kept].
func for_someone(who: String, web: Web, warmth: float) -> Array:
	var out := []
	var fresh := 0
	for m in kept:
		if m.by == who or not web.may_go(m.address):
			continue
		if m.seen.has(who):
			if m.seen[who] > 0.6:
				out.append([m.address, 0.4 * m.seen[who], m.by, true])
		elif fresh < 6: # nobody goes through all of them at once
			fresh += 1
			out.append([m.address, (3.0 + 3.0 * clampf(warmth, -0.6, 1.0) if m.by == "you" else 1.4) / sqrt(fresh), m.by, true])
	var trail := 0
	for v in lately:
		if v.by != who and trail < 4 and Page.host_of(v.address) != Page.host_of(Web.HOME) and web.may_go(v.address) and find(v.address).is_empty():
			trail += 1
			out.append([v.address, 0.35, v.by, false])
	return out


static func _named(title: String, address: String) -> String:
	title = Gate.plain(title).strip_edges().left(80)
	return title if title != "" else Page.host_of(address)


# --- Saving --------------------------------------------------------------------------------

func to_data() -> Dictionary:
	return {"kept": kept.duplicate(true), "lately": lately.duplicate(true)}


func from_data(d: Variant) -> void:
	kept = []
	lately = []
	if not d is Dictionary:
		return
	for row: Array in [["kept", kept, KEPT], ["lately", lately, LATELY]]:
		for m: Variant in d.get(row[0]) if d.get(row[0]) is Array else []:
			if m is Dictionary and m.get("address") is String and m.address.begins_with("http") and m.address.length() <= 1000 and m.get("title") is String and m.get("by") is String and m.get("at") is float and row[1].size() < row[2]:
				var one := {"address": m.address, "title": m.title.left(80), "by": m.by.left(20), "at": m.at}
				if row[0] == "kept":
					one.seen = {}
					for who: Variant in m.get("seen") if m.get("seen") is Dictionary else {}:
						if m.seen[who] is float:
							one.seen[str(who).left(20)] = m.seen[who]
				row[1].append(one)
	changed.emit()
