class_name Chart
extends RefCounted
## Numbers you can walk around. A list on a page, such as how tall some mountains are, becomes a row of towers that are
## exactly that much taller than each other. {"of": what is counted, "rows": [[name, number], ...]}

const MOST := 8


## The first table on the page with names on one side and numbers on the other, or {}.
static func in_page(page: Page) -> Dictionary:
	for t: Dictionary in page.tables:
		var rows := []
		for r: Array in t.rows:
			var n := number(r[1])
			if n > 0.0 and Gate.kind_words(r[0]) and r[0].length() > 1 and not rows.any(func(o: Array) -> bool: return o[0] == r[0]):
				rows.append([r[0].left(40), n])
		if rows.size() < 4 or t.of == "": # a box of facts isn't a list
			continue
		rows = rows.slice(0, MOST)
		var most := 0.0
		var least := INF
		for r: Array in rows:
			most = maxf(most, r[1])
			least = minf(least, r[1])
		if most / least < 1.04 or most / least > 400.0: # all the same, or most of them nothing
			continue
		var c := {"of": Gate.plain(t.of).left(60), "rows": rows}
		if is_sound(c) and not Reader._match("(?i)\\b(?:year|date|rank|no\\.?|killed|deaths?|casualties|born)\\b", c.of):
			return c
	return {}


## "8,849 m" -> 8849
static func number(text: String) -> float:
	var hit := Reader._match("^[^\\d]{0,3}(\\d{1,3}(?:[, ]\\d{3})+|\\d+)(\\.\\d+)?", text.strip_edges())
	return float(hit.get_string(1).replace(",", "").replace(" ", "") + hit.get_string(2)) if hit else 0.0


static func is_sound(c: Variant) -> bool:
	if not c is Dictionary or not c.get("of") is String or c.of.length() > 60 or not c.get("rows") is Array or c.rows.size() < 4 or c.rows.size() > MOST:
		return false
	return c.rows.all(func(r: Variant) -> bool: return r is Array and r.size() == 2 and r[0] is String and r[0].length() <= 40 and r[1] is float and r[1] > 0.0 and r[1] < 1e13)


static func recipe(name: String, c: Dictionary, colors: Array) -> Dictionary:
	var most := 0.0
	for r: Array in c.rows:
		most = maxf(most, r[1])
	var many: int = c.rows.size()
	var from := -(many * 3 - 1) / 2
	var parts := [{"shape": "box", "at": [0, 0, 0], "size": [many * 3 + 1, 1, 7], "color": 3}]
	for i in many:
		var tall := maxi(roundi(c.rows[i][1] / most * 27.0), 1)
		parts.append({"shape": "box", "at": [from + i * 3 + 0.5, 1, 0], "size": [2, tall, 4], "color": i % 3})
		parts.append({"shape": "box", "at": [from + i * 3 + 0.5, tall, 0], "size": [2, 1, 4], "color": 4 + i % 2})
	return {"name": name, "colors": colors, "parts": parts}


static func told(c: Dictionary) -> String:
	var top: Array = c.rows[0]
	var low: Array = c.rows[0]
	for r: Array in c.rows:
		top = r if r[1] > top[1] else top
		low = r if r[1] < low[1] else low
	return "Each one is as tall as its number%s. The tallest is %s, %s. The smallest is %s, %s." % [" (%s)" % c.of.to_lower() if c.of != "" else "", top[0], words(top[1]), low[0], words(low[1])]


static func words(n: float) -> String:
	if n < 1000.0:
		return ("%.2f" % n).rstrip("0").rstrip(".")
	var s := str(roundi(n))
	for at in range(s.length() - 3, 0, -3):
		s = s.insert(at, ",")
	return s
