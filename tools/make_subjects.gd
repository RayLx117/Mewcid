extends SceneTree
## Makes data/subjects.txt: thousands of things the cat could get interested in, each with its
## understanding card. Only needed again to change that list. Give it a file with
## {"plan|tags": [titles]} and one with {title: {"to", "missing", "dis", "d": description, "x": text}}:
##   godot --headless --path . --script tools/make_subjects.gd -- subjects.json articles.json

const HEAD := "# What the cat already knows about, for when there is no internet. Made by tools/make_subjects.gd.
# name, title, grammar, plan, tags, what it does, colors, how stretched, what it leads to, one fact.
# The facts and titles come from Wikipedia (en.wikipedia.org), by its authors, CC BY-SA 4.0. See data/CREDITS.md.\n"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var plans: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var articles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[1]))
	var cards := {}
	var texts := {}
	var left_out := {}
	for key: String in plans:
		var plan := key.get_slice("|", 0)
		var tags := Array(key.get_slice("|", 1).split(" ", false))
		for title: String in plans[key]:
			var a: Dictionary = articles.get(title, {})
			var why := _problem(title, plan, a)
			if why != "":
				if not left_out.has(why):
					left_out[why] = []
				left_out[why].append(title)
				continue
			var c := Reader.card(title, plan, tags, a.d, a.x)
			if cards.has(c.name) or StarterDesigns.TAGS.has(c.name) or c.name.length() > 30:
				continue
			if a.to != title: # the article is about something wider, so its name isn't what this is called
				c.title = a.to if not a.to.contains(";") else title
			cards[c.name] = c
			texts[c.name] = Gate.plain(a.x)
	_find_leads(cards, texts)
	var lines := PackedStringArray()
	var names := cards.keys()
	names.sort()
	for name: String in names:
		lines.append(Cards.to_line(cards[name]))
	var file := FileAccess.open("res://data/subjects.txt", FileAccess.WRITE)
	file.store_string(HEAD + "\n".join(lines) + "\n")
	file.close()
	print("%d subjects" % cards.size())
	for why: String in left_out:
		print("%s: %d, such as %s" % [why, left_out[why].size(), ", ".join(PackedStringArray(left_out[why].slice(0, 25)))])
	quit()


func _problem(title: String, plan: String, a: Dictionary) -> String:
	if not BodyPlans.has(plan) and not StarterDesigns.TAGS.has(plan):
		return "no plan " + plan
	if a.is_empty():
		return "not looked up"
	if a.missing:
		return "no article"
	if a.dis:
		return "many meanings"
	var d: String = a.d.to_lower()
	if title[0].is_valid_int() and not title[1] in "D2":
		return "just a number"
	if RegEx.create_from_string("^(extinct )?(genus|family|order|subfamily|class|clade|species) of").search(d) and not title.contains(" ") and not a.x.substr(1).contains(title.to_lower()) and not a.x.begins_with(title + "s "):
		return "a Latin name"
	for word: String in ["fictional", "character", "video game", "film", "brand", "company", "franchise", "trademark", "television", "manga", "comic", "superhero", "band", "album", "song", "extinct people", "surname", "politician"]:
		if d.contains(word):
			return word
	if not Gate.kind_words(title + ". " + a.d):
		return "unkind"
	if Gate._stop.search_all(a.x.left(1200)).size() > 3:
		return "mostly unkind"
	return ""


## What its article talks about that is also in the list.
func _find_leads(cards: Dictionary, texts: Dictionary) -> void:
	var by_word := {}
	for name: String in cards:
		by_word[name.to_lower()] = name
	for r in StarterDesigns.LIST:
		by_word[r.name] = r.name
	const DULL := ["eye", "boat", "world", "water", "sun", "earth", "color", "wood", "metal", "glass", "paper", "fruit", "animal", "bird", "plant", "fish", "tree", "tail", "head", "leaf", "flower", "root", "ball", "box", "wheel", "ring", "star", "house", "book", "table"]
	for name: String in cards:
		var words: PackedStringArray = texts[name].to_lower().replace(",", "").replace(".", " .").replace("'s ", " ").split(" ", false)
		var found := {}
		for i in words.size():
			for n: int in [4, 3, 2, 1]:
				if i + n > words.size():
					continue
				var phrase := " ".join(words.slice(i, i + n))
				var last := words[i + n - 1]
				var single := phrase.left(phrase.length() - last.length()) + Reader._one(last)
				var hit: String = by_word.get(phrase, by_word.get(single, ""))
				if hit != "" and hit != name and phrase.length() > 2:
					found[hit] = found.get(hit, 0.0) + (0.3 if DULL.has(single) else 1.0) * (1.0 + 0.5 * (n - 1)) * (1.0 if i > 25 else 0.7)
					break
		var hits := found.keys()
		hits.sort_custom(func(a: String, b: String) -> bool: return found[a] > found[b])
		cards[name].leads = hits.slice(0, 8)
