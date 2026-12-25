class_name Meaning
extends RefCounted
## You asked for something, and he isn't sure what that is. Then he does what anybody would: he asks the internet under the table. The
## search engine that answers whole sentences (see ask_web.gd) is told what somebody wants from a builder, and says what it's about, which
## colors it has, what the ground is made of and how it looks. With that he goes on: what you said yourself always counts more.

const MOST := 150                # letters of yours that go there
const LINES := {"theme": 40, "colors": 60, "material": 60, "look": 220}


static func question(words: String, about: String) -> String:
	return ("I am a builder in a block building game. A player told me: \"%s\". It is about %s. What do they want? Answer only these four lines. THEME: two to four words to search pictures with. COLORS: three plain color names. MATERIAL: one or two words. LOOK: one short sentence." \
			% [Gate.cut(Gate.plain(words).replace("\"", "'").strip_edges(), MOST), about]).left(AskWeb.ROOM)


## done gets {"theme", "colors": [names], "material", "look"}, only what came, or {}. What is private stays here.
static func ask(world: World, words: String, about: String, done: Callable) -> void:
	if YourWords.is_private(words) or not Gate.kind_words(words) or not world.ask_web.is_there() or world.ask_web.is_busy():
		done.call({})
		return
	var full := question(words, about)
	world.ask_web.explain(full, func(text: String) -> void: done.call(read(text, full)))


## What stands on the page behind each of the four words. The question itself may stand there, too.
static func read(text: String, asked := "") -> Dictionary:
	var out := {}
	var plain := RegEx.create_from_string("\\*+|#+|\\[\\d+\\]|`").sub(text.replace("’", "'"), "", true)
	if asked != "":
		plain = plain.replace(asked, " ")
	for hit in Pastime._match("(?i)\\b(theme|colou?rs|material|look)\\s*:\\s*(.+?)(?=\\s*\\b(?:theme|colou?rs|material|look)\\s*:|\\n|$)").search_all(plain):
		var key := hit.get_string(1).to_lower().replace("colours", "colors")
		var says := Gate.cut(Gate.plain(hit.get_string(2)).strip_edges().rstrip("."), LINES[key])
		if says == "" or says.begins_with("two to four words") or says.begins_with("three plain") or says.begins_with("one or two words") or says.begins_with("one short sentence") or not Gate.kind_words(says):
			continue
		if key == "colors":
			var names := []
			for c in Pastime._match("(?i)\\b(%s)\\b" % "|".join(PackedStringArray(WayLook.COLORS.keys()))).search_all(says):
				if not names.has(c.get_string(1).to_lower()):
					names.append(c.get_string(1).to_lower())
			if not names.is_empty():
				out[key] = names.slice(0, 4)
		else:
			out[key] = says.to_lower() if key == "theme" else says
	return out


## The same in one line that his own ears understand.
static func told(m: Dictionary) -> String:
	var out := PackedStringArray()
	if m.has("colors"):
		out.append("%s walls" % m.colors[0] + (" with a %s roof" % m.colors[1] if m.colors.size() > 1 else ""))
	if m.has("material"):
		out.append("made of " + m.material)
	if m.has("look"):
		out.append(m.look)
	return ". ".join(out)


## What you want different about a building. If he can't make anything of it, he asks first. done gets the words he works with.
static func clearer(world: World, words: String, about: String, done: Callable) -> void:
	if not Manner.read(words, "").is_empty() or Deeds._is_a_change(words):
		done.call(words)
		return
	ask(world, words, about, func(m: Dictionary) -> void: done.call((words + ". " + told(m)).strip_edges().left(300) if not m.is_empty() else words))
