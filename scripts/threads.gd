class_name Threads
extends RefCounted
## Threads to numbers on web pages. Where nobody offers a service that can be asked, an animal can still notice that a
## number on a page has changed since it was last there, or changes while it looks at it. Then it ties a thread to
## it, and anything in this world can hang on that: how many people looked at a bird today, how full a harbor is,
## how often somebody clicked on a button.
##
## A page that holds its numbers in its plain text is read again now and then, never more than twice an hour, and only where
## the site has nothing against that (its robots.txt says so). Otherwise the animal has to go and look for itself.
## Only the number is taken. The words next to it are how it's found again.

const PAGES := 60              # remembered with their numbers
const EACH := 14               # numbers of one page
const MOST := 24               # threads
const EVERY := 40.0            # minutes
const LABEL := 60

var all := {}                  # id -> {"address", "label", "title", "value", "low", "high", "moved": how often, "at": unix, "where": its place in the plain text, "" if only a visit can tell, "by"}
var used := {}                 # ids of the ones something hangs on, or did
var fresh := ""                # the newest one, that nothing hangs on yet
var seen := {}                 # page -> {"at", "n": {label: number}}


## "1,234.5", "1.234,5" and "1 234" as a number, or NAN.
static func number_in(text: String) -> float:
	var t := Gate.plain(text).replace(" ", "").replace("'", "").replace("$", "").replace("+", "")
	var digits := RegEx.create_from_string("-?\\d[\\d.,]*").search(t)
	if digits == null:
		return NAN
	t = digits.get_string().trim_suffix(".").trim_suffix(",")
	var dot := t.rfind(".")
	var comma := t.rfind(",")
	if comma >= 0 and dot >= 0:
		t = t.replace(",", "") if dot > comma else t.replace(".", "").replace(",", ".")
	elif comma >= 0:
		t = t.replace(",", "") if t.count(",") > 1 or t.length() - comma == 4 else t.replace(",", ".")
	elif t.count(".") > 1:
		t = t.replace(".", "")
	return float(t) if t.is_valid_float() and t.length() < 18 else NAN


## Words that find the number again: no digits in them, and nothing it shouldn't read.
static func label_of(text: String) -> String:
	var out := Gate.plain(text).strip_edges().trim_suffix(":").strip_edges().left(LABEL)
	if out.length() < 3 or RegEx.create_from_string("\\d").search(out) or not RegEx.create_from_string("[A-Za-z]{3}").search(out) or not Gate.kind_words(out) or Gate.is_notice(out):
		return ""
	return out


static func id_of(address: String, label: String) -> String:
	return ("%s|%s" % [Surfing.page_key(address), label.to_lower()]).sha256_text().left(12)


## It looks at a page. Gives back the threads to numbers that are not what they were.
func look_at(page: Page, who: String) -> Array[String]:
	var out: Array[String] = []
	if page.numbers.is_empty() or page.secret:
		return out
	var key := Surfing.page_key(page.address)
	var now := Time.get_unix_time_from_system()
	var before: Dictionary = seen.get(key, {"at": now, "n": {}})
	var n: Dictionary = before.n
	for row in page.numbers:
		var id := id_of(page.address, row.label)
		if all.has(id):
			if note(id, row.value):
				out.append(id)
		elif n.has(row.label) and not is_equal_approx(n[row.label], row.value) and _room():
			all[id] = {"address": page.address.get_slice("#", 0), "label": row.label, "title": Surfing.short_title(page.title), "value": row.value, "low": minf(n[row.label], row.value), "high": maxf(n[row.label], row.value),
					"moved": 1, "at": now, "where": "", "by": who}
			fresh = id
			out.append(id)
		if n.has(row.label) or n.size() < EACH:
			n[row.label] = row.value
	before.at = now
	seen[key] = before
	if seen.size() > PAGES:
		var oldest := key
		for k: String in seen:
			if seen[k].at < seen[oldest].at:
				oldest = k
		seen.erase(oldest)
	return out


## When there are enough, the oldest one that nothing hangs on is let go.
func _room() -> bool:
	if all.size() < MOST:
		return true
	var oldest := ""
	for id: String in all:
		if not used.has(id) and id != fresh and (oldest == "" or all[id].at < all[oldest].at):
			oldest = id
	return oldest != "" and all.erase(oldest)


## A new value. True if it isn't what it was.
func note(id: String, value: float) -> bool:
	if not all.has(id) or not is_finite(value):
		return false
	var t: Dictionary = all[id]
	t.at = Time.get_unix_time_from_system()
	if is_equal_approx(t.value, value):
		return false
	t.value = value
	t.low = minf(t.low, value)
	t.high = maxf(t.high, value)
	t.moved += 1
	return true


## 0 to 1, between the least and the most it has ever been.
func level(id: String) -> float:
	var t: Dictionary = all.get(id, {})
	return inverse_lerp(t.low, t.high, t.value) if not t.is_empty() and t.high > t.low else 0.5


func name_of(id: String) -> String:
	var t: Dictionary = all.get(id, {})
	return "the number of \"%s\" on %s" % [t.label.to_lower(), Page.host_of(t.address)] if not t.is_empty() else "a number that isn't there anymore"


## The ones about something, or else all of them.
func about(name: String) -> Array:
	var near := all.keys().filter(func(id: String) -> bool: return all[id].title.containsn(name) or all[id].label.containsn(name))
	return near if not near.is_empty() else all.keys()


# --- Reading it from the plain text of a page ------------------------------------------------------

## Every number that stands next to these words in the source of a page: {where: number}. "0a" is behind them the first
## time they come, "0b" in front of them. That way the same place can be read again.
static func find_in(html: String, label: String) -> Dictionary:
	var text := html.left(1500000)
	for cut: String in ["(?is)<(script|style|template|noscript)\\b.*?</\\1>", "(?s)<!--.*?-->"]:
		text = RegEx.create_from_string(cut).sub(text, " ", true)
	text = RegEx.create_from_string("(?s)<[^>]{0,2000}>").sub(text, " ", true)
	text = text.replace("&nbsp;", " ").replace("&#160;", " ").replace("&amp;", "&").replace("&thinsp;", "").replace("&#8239;", " ")
	text = Gate.plain(RegEx.create_from_string("\\s+").sub(text, " ", true))
	var out := {}
	var from := 0
	var number := RegEx.create_from_string("-?\\d[\\d.,]*(?: \\d{3}\\b)*")
	for i in 6: # the same words may stand there more than once
		var at := text.findn(label, from)
		if at < 0:
			break
		from = at + label.length()
		var after := number.search(text.substr(from, 60))
		var ahead := number.search_all(text.substr(maxi(at - 34, 0), mini(at, 34)))
		if after:
			out["%da" % i] = number_in(after.get_string())
		if not ahead.is_empty():
			out["%db" % i] = number_in(ahead[-1].get_string())
	for where: String in out.keys():
		if is_nan(out[where]):
			out.erase(where)
	return out


## The place that says what was seen on the screen a while ago, or nearly.
static func place_of(found: Dictionary, value: float) -> String:
	var best := ""
	for where: String in found:
		if best == "" or absf(found[where] - value) < absf(found[best] - value):
			best = where
	return best if best != "" and absf(found[best] - value) <= maxf(absf(value) * 0.2, 5.0) else ""


## May a program read this address? robots: what the site says about that, in robots.txt.
static func allowed(robots: String, address: String, name := "virtualpet") -> bool:
	var path := "/" + address.get_slice("://", 1).get_slice("#", 0).split("/", true, 1)[1] if address.get_slice("://", 1).contains("/") else "/"
	var groups := {}           # who -> [[allow?, path], ...]
	var who: Array[String] = []
	var naming := false
	for raw in robots.left(500000).split("\n"):
		var line := raw.get_slice("#", 0).strip_edges()
		var key := line.get_slice(":", 0).strip_edges().to_lower()
		var what := line.substr(line.find(":") + 1).strip_edges() if line.contains(":") else ""
		if key == "user-agent":
			if not naming:
				who = []
			naming = true
			who.append(what.to_lower())
			if not groups.has(what.to_lower()):
				groups[what.to_lower()] = []
		elif key in ["allow", "disallow"]:
			naming = false
			for w in who:
				if what != "":
					groups[w].append([key == "allow", what])
	var rules: Array = groups.get(name, groups.get("*", []))
	var longest := -1
	var ok := true
	for r: Array in rules:
		var form: String = r[1]
		var ends := form.ends_with("$")
		if not (path + ("" if ends else "*")).match(form.trim_suffix("$").replace("?", "\\?") + ("" if ends else "*")) and not path.begins_with(form):
			continue
		if form.length() > longest or (form.length() == longest and r[0]):
			longest = form.length()
			ok = r[0]
	return ok


# --- Keeping --------------------------------------------------------------------------------------

func to_data() -> Dictionary:
	return {"all": all.duplicate(true), "seen": seen.duplicate(true), "fresh": fresh, "used": used.keys()}


func from_data(d: Variant) -> void:
	if not d is Dictionary:
		return
	if d.get("all") is Dictionary:
		for id: Variant in d.all:
			var t: Variant = d.all[id]
			if id is String and t is Dictionary and t.get("address") is String and t.address.begins_with("https://") and t.get("label") is String and label_of(t.label) == t.label and t.get("title") is String \
					and ["value", "low", "high", "at"].all(func(k: String) -> bool: return t.get(k) is float and is_finite(t[k])):
				all[id] = {"address": t.address, "label": t.label, "title": t.title.left(120), "value": t.value, "low": t.low, "high": t.high, "at": t.at, "moved": int(t.get("moved", 1)), "where": str(t.get("where", "")), "by": str(t.get("by", "cat"))}
	if d.get("seen") is Dictionary:
		for key: Variant in d.seen:
			var s: Variant = d.seen[key]
			if key is String and s is Dictionary and s.get("at") is float and s.get("n") is Dictionary and seen.size() < PAGES:
				var n := {}
				for label: Variant in s.n:
					if label is String and s.n[label] is float and n.size() < EACH:
						n[label] = s.n[label]
				seen[key] = {"at": s.at, "n": n}
	if d.get("used") is Array:
		for id: Variant in d.used:
			if all.has(id):
				used[id] = true
	if d.get("fresh") is String and all.has(d.fresh):
		fresh = d.fresh
