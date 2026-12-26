class_name PlainTalk
extends RefCounted
## How one talks with somebody one likes: hear what was said, say something about just that, and ask when one wants to know more.
## This goes before all the lines somebody thought up (smalltalk.gd, telling.gd). What it says about itself is looked up: what it made,
## read, likes and is afraid of in this world. What it can't know, it doesn't pretend to: then the web helps out (ask_web.gd).

const DEEP := 3                 # questions in a row about one thing, then it only listens
const LASTS := 150.0
const LOW := "tired|exhausted|sleepy|hungry|thirsty|bored|sad|down|sick|ill|happy|excited|nervous|scared|anxious|worried|stressed|lonely|angry|mad|annoyed|frustrated|hurt|cold|hot|proud|confused|busy|better|okay|fine|good|great|upset|jealous|embarrassed|glad"
## [how they feel, tone, what one says to it (all | cat | raccoon would say the same), what it asked by that]
const FEELS := [
	["tired|exhausted|sleepy", "plain", "did you sleep badly?|then rest a little. i'll be quiet.|me too, sometimes. do you want to sit down?", "sleep"],
	["hungry|thirsty", "plain", "then go and get something! i'll wait here.|what are you going to have?", "have"],
	["bored", "idea", "we could look something up, or build something. which one?|then let's do something. what do you feel like?", "which"],
	["sad|down|upset|hurt", "sad", "oh no. what happened?|i'm sorry. do you want to tell me about it?", "happened"],
	["sick|ill", "sad", "oh no. get well soon. are you drinking enough?|that's no fun. do you have to stay in bed?", "sick"],
	["happy|great|glad|better|proud|good", "happy", "yay! what happened?|i like that. why? tell me.", "good"],
	["excited", "happy", "ooh, what for?|tell me! what is it?", "good"],
	["nervous|scared|anxious|worried|stressed", "sad", "what are you worried about?|i know that feeling. what is it about?", "happened"],
	["lonely", "sad", "you're not alone now. i'm here.|then stay a while. do you want to do something together?", ""],
	["angry|mad|annoyed|frustrated|jealous", "plain", "what happened?|oh. who did what?", "happened"],
	["cold|hot", "plain", "is it that bad outside?|then stay here with me.", ""],
	["confused", "plain", "about what?|me too, sometimes. what don't you get?", "happened"],
	["busy", "plain", "with what?|that's okay. come back when you're done.", "with"],
	["okay|fine", "plain", "only okay?|okay is good, too.", ""],
	["embarrassed", "plain", "why? what happened?|that goes away. it always does.", "happened"],
]
## What somebody did, and what one asks then.
const DID := [
	["watched|saw|seen", "was it good?|what was it about?", "good"], ["read", "is it a good one?|what's it about?", "good"], ["ate|had|cooked|baked|tried", "was it good?|yum. did you like it?", "good"],
	["played", "did you win?|was it fun?", "win"], ["won", "you won? great! was it hard?|congratulations! how did you do it?", "how"], ["lost", "oh no. are you sad about it?|oh. maybe next time.", "sad"],
	["finished|completed|passed", "good job! was it hard?|nice! are you proud?", "good"], ["failed|missed", "oh no. can you try again?|that happens. do you want to talk about it?", "sad"],
	["went|visited|flew|drove|traveled|walked|been", "how was it?|was it nice there?", "how"], ["met", "who are they? are they nice?|what are they like?", "how"],
	["made|built|drew|painted|wrote|created", "can i see it?|what does it look like?", "how"], ["learned|learnt", "what's it like? is it hard?|cool. can you teach me?", "how"],
	["broke|dropped|spilled|ruined", "oh no. can you fix it?|oops. was it something important?", "good"], ["found", "where was it?|lucky! what will you do with it?", "how"],
	["bought|got|ordered", "what's it like?|nice. do you like it?", "good"], ["slept", "did you dream something?|long enough?", "good"], ["started|began", "how is it going?|do you like it so far?", "good"],
	["worked|studied|cleaned", "are you done now?|that sounds like a lot. are you tired?", "good"], ["dreamed|dreamt", "was it a good dream or a bad one?|tell me. what happened in it?", "happened"],
	["fell|crashed", "oh no! are you okay?|ouch. did it hurt?", "good"], ["cried", "oh. what happened?|i'm sorry. are you better now?", "happened"],
]
const NEAR := "mom|mum|mother|dad|father|brother|sister|friend|best friend|boss|teacher|neighbou?r|girlfriend|boyfriend|wife|husband|son|daughter|grandma|grandpa|uncle|aunt|cousin|roommate|coworker|partner|kid|baby"
const PETS := "dog|cat|puppy|kitten|hamster|rabbit|bunny|parrot|bird|fish|horse|turtle|snake|lizard|guinea pig|rat|mouse|chicken|goat|cow|pig|pet|ferret|frog"
const FOODS := ["pizza", "apples", "pancakes", "noodles", "cheese", "strawberries", "soup", "bread", "cookies", "popcorn", "watermelon", "rice"]
const FAVORITES := {"season": ["autumn", "winter", "spring", "summer"], "number": ["7", "3", "12", "4", "100"], "day": ["saturday", "friday", "sunday"], "weather": ["rain", "snow", "fog", "sun"]}

var topic := {}                 # {"word", "he", "name"}
var asked := ""                 # what it wanted to know last
var _at := -1e6
var _deep := 0
var _last := ""                 # what you asked it, for "why?" and "and you?"
var _why := ""
var _m: CatMind


func _init(mind: CatMind) -> void:
	_m = mind


func _f() -> Feelings:
	return _m.feelings


static func _re(pattern: String) -> RegEx:
	return Pastime._match("(?i)" + pattern)


func _is_fresh() -> bool:
	return _f().age - _at < LASTS * maxf(_m.pace, 1.0)


## A number of its own for everything, the same as long as this world lasts. So it likes pizza tomorrow, too.
func _own(word: String) -> float:
	return float(absi(hash("%s %.4f %s" % [_m.whose, _f().who.get("open", 0.0), word])) % 1000) / 1000.0


## How much it likes that, 0 to 1: what it lived through with it counts most.
func likes(word: String) -> float:
	var one := Pastime.one_of(word)
	for name: String in [word, one]:
		if _f().subjects.has(name):
			return clampf(0.45 + 0.6 * float(_f().subjects[name].interest), 0.0, 1.0)
	if one != "": # it loves tawny owls, so it likes owls
		var most := 0.0
		for name: String in _f().subjects:
			if name.to_lower().ends_with(" " + one.to_lower()):
				most = maxf(most, float(_f().subjects[name].interest))
		if most > 0.0:
			return clampf(0.45 + 0.6 * most, 0.0, 1.0)
	return 0.25 + 0.75 * _own(one)


## What you can wear, and where that is in your look.
const YOURS := {"hat": "hat", "cap": "hat", "helmet": "hat", "crown": "hat", "hair": "hair", "glasses": "glasses", "shoes": "shoes", "boots": "shoes", "shirt": "top", "clothes": "top", "dress": "top", "pants": "legs", "trousers": "legs", "cape": "back", "wings": "back", "backpack": "back", "tail": "tail", "ears": "ears", "head": "head", "beard": "beard", "eyes": "eyes", "gloves": "hands", "necklace": "neck", "scarf": "neck", "face": "eyes"}


func _row(says: String, tone := "plain", wants := "", because := "") -> Dictionary:
	asked = wants
	_why = because
	_at = _f().age
	_deep = _deep + 1 if wants != "" else 0
	return {"says": _f().pick(says), "tone": tone, "asks": wants}


## "I have a little brother": nothing about how something here should look.
static func is_about_you(said: String) -> bool:
	return _re("^(?:and |but |so |well |also )*(?:i|we)(?:'ve)? (?:have|got|just got|also have) (?:a |an |one |two |three |four |\\d )(?:\\w+ )?(?:%s|%s)s?[.! ]*$" % [NEAR, PETS]).search(said) != null


func other_name() -> String:
	return _of("the raccoon", "the cat")


func _of(cat: String, raccoon: String) -> String:
	return cat if _m.whose == "cat" else raccoon


## What it answers, or {} if that's for somebody else to find words for.
func reply(text: String) -> Dictionary:
	var said := _re("^(?:(?:so|well|oh|ok|okay|hey|and|but|anyway|um+|uh+|hm+|yeah|btw|by the way|you know what|guess what|honestly|actually|also|today|just now)[,.!?]* )+").sub(text.to_lower().strip_edges(), "")
	var asks := said.ends_with("?") or _re("^(?:what|who|where|when|why|how|which|do|does|did|are|is|was|were|can|could|will|would|have|has|should|want (?:some|one|to)|you want)\\b").search(said) != null
	said = said.rstrip("?!., ")
	if said == "" or said.length() > 160:
		return {}
	var out := {}
	if not asks:
		out = _your_favorite(said)
	if out.is_empty() and _is_fresh():
		out = _goes_on(said, asks)
	if out.is_empty():
		var had := asked
		asked = ""
		out = _about_me(said) if asks or said.begins_with("tell me") else _about_you(said)
		if out.is_empty() and not asks and _is_fresh() and had in ["how", "best", "does", "which", "have", "with", "same"] and said.split(" ", false).size() <= 4 \
				and not _re("^(?:i|you|he|she|we|they|that|this|it|no|not|thanks?|sorry|bye|good ?night|gn|idk|okay|ok|please|hi|hello|hey|stop|come|make|show|tell|build|draw|look|go|let's|can)\\b|'s\\b").search(said):
			out = _row("oh, nice.|cool!|that sounds good.|okay, cool.", "happy") # it's what it had asked for
	return out


## "My favorite color is blue", or just "blue" after it asked. It keeps that.
func _your_favorite(said: String) -> Dictionary:
	var told := _re("^my (?:all-?time )?fav(?:ou?rite|e)? (\\w+(?: \\w+)?) (?:is|are|was|has always been) (?:probably |definitely |now |still )*(.{2,30}?)(?: now)?$").search(said)
	var of := told.get_string(1) if told else (asked.trim_prefix("your ") if _is_fresh() and asked.begins_with("your ") else "")
	var it := told.get_string(2) if told else (Remarks.short_of(said) if of != "" and _re("^(?:i|we|you|he|she|they|what|let'?s|my|idk|dunno|no idea|nothing|none|no|nope|yes|not sure|make|build|come|look|can|hi|hello|hey|thanks?|that'?s|okay|ok|cool)\\b").search(said) == null and said.split(" ").size() < 5 else "")
	if of == "" or it == "" or not Gate.kind_words(it) or not _m._with_you.has_favorite(of, it):
		return {}
	return _row("%s! okay, i'll remember that.|%s? nice! i like that, too.|ooh, %s. good choice!".replace("%s", it), "happy")


# --- It had asked something, or you want to know why -----------------------------------------------------

func _goes_on(said: String, asks: bool) -> Dictionary:
	if _re("^(?:why|how come|why not|why is that|why do you (?:think|say) (?:that|so)|really why)$").search(said):
		if _why != "":
			return _row(_why)
		return {}
	if _re("^(?:(?:and |what |how )*(?:about )?(?:you|yours)|and you|wbu|hbu|do you)$").search(said) and _last != "":
		return _about_me(_last)
	if asks or asked == "" or _re("^(?:thank|thx|ty\\b|sorry|bye|good ?night|gotta go|(?:i'm|i am) (?:back|here|home|done|off|going|leaving)\\b|see (?:you|ya)|stop|hello|hi\\b|hey\\b)").search(said):
		return {}
	var short := said.split(" ", false).size() <= 6
	if _re("^(?:because|cause|cuz|bc)\\b").search(said) and asked in ["why", "how", "same", "happened"]:
		return _row("oh, i see. that makes sense.|ah, okay. now i understand.|oh, okay. that's a good reason.")
	var yes := _re("^(?:yes|yeah|yep|yup|sure|of course|it was|he is|she is|they are|very|totally|a lot|so (?:good|much|fun)|i did|i am|definitely|kind of|a (?:bit|little))\\b").search(said) != null
	var no := _re("^(?:no|nah|nope|not (?:really|yet|at all|much)|never|it wasn't|i didn't|i'm not)\\b").search(said) != null
	var name: String = topic.get("name", "")
	var it: String = name if name != "" else topic.get("he", "it")
	var had := asked
	if had == "name" and short and not yes and not no:
		var called := _re("^(?:(?:his|her|its|their|the) name(?:'s| is)|(?:he|she|it|they)(?:'s| is|'re| are)(?: called| named)?|i (?:call|named) (?:him|her|it|them)|called|named)? ?([a-z][a-z' -]{1,18})$").search(said)
		if called and Gate.kind_words(called.get_string(1)):
			var whose := _re("^(his|he|her|she|their|they)\\b").search(said)
			if whose:
				topic.he = {"his": "he", "he": "he", "her": "she", "she": "she"}.get(whose.get_string(1), "they")
			return _named(called.get_string(1).strip_edges())
	if had == "old" and _re("\\b(?:\\d+|one|two|three|four|five|six|seven|eight|nine|ten|a few|months?|weeks?)\\b").search(said):
		return _row("still young, then! what does %s like to do?|oh, okay. does %s like to play?" % [it, it], "happy", "does")
	var place := _re("^(?:(?:i|we) (?:went|was|were|am|are) |it was |just )?(?:to|in|at|on) (?:the )?([a-z][a-z' -]{2,24})$").search(said) if had in ["where", "best"] else null
	if place:
		return _row("%s? cool! what did you do there?|%s! what was the best part?" % [place.get_string(1), place.get_string(1)] if had == "where" else "nice! what did you do there?", "happy", "best")
	if had == "with" and _re("^(?:it's |its |it is )?(?:about )[a-z]").search(said):
		var what := _re("about (?:the )?([a-z][a-z' -]{2,24})$").search(said)
		if what:
			return _row("%s? do you like that?|%s? cool. is it hard?" % [what.get_string(1), what.get_string(1)], "plain", "good")
	if had == "who" and short and not no:
		return _row("nice. say hi from me!|that sounds good. have fun, you two.", "happy")
	if had == "good" and yes and not short: # "yeah, it was about a robot"
		return _row("oh, cool! would you do it again?|haha, nice! i want that, too.|cool! what was the best part?", "happy", "best")
	if had in ["win", "good", "sleep", "sick"]:
		if yes:
			return _row({"win": "yay! well done.|great! i knew it.", "good": "nice. what was the best part?|good! i'm happy for you.", "sleep": "then go to bed early tonight. promise?|oh. poor you.", "sick": "good. rest a lot.|okay. get better soon."}[had], "happy" if had != "sleep" else "plain", "best" if had == "good" and _deep < DEEP else "")
		if no:
			return _row({"win": "oh well. was it fun anyway?|next time!", "good": "aw. why not?|oh. that's a pity.", "sleep": "then what makes you so tired?|hm. maybe you need a break.", "sick": "you should. go and drink something, okay?|then do that first."}[had], "plain", "happened" if had == "good" and _deep < DEEP else "")
	var a_what := _re("^(?:it's|its|it is|it was|that's) (?:an? |my |the )([a-z][a-z' -]{2,24})$").search(said)
	if a_what and had in ["how", "good", "best", "which"] and Gate.kind_words(a_what.get_string(1)):
		return _row("%s? cool! what color is it?|ooh, %s! i like it.|%s? nice!".replace("%s", Cards.a(a_what.get_string(1))), "happy", "how")
	if had in ["happened", "why"] and not no:
		var other_thing := _about_you(said)
		if not other_thing.is_empty():
			return other_thing
		var bad := Gist.is_sad(said) or _re("\\b(?:yell\\w*|shout\\w*|mean|unfair|died|dead|lost|broke|broken|fired|fight|fought|hurt|sick|late|bad|worst|alone|cried|wrong|angry|mad)\\b").search(said) != null
		if bad:
			return _row("oh no. that's not nice. are you okay?|i'm sorry. that sounds hard. are you better now?|oh. i would be sad, too. can i do something?", "sad", "okay" if _deep < DEEP else "")
		return _row("oh, i see.|okay. now i understand.|oh, okay.")
	if no and had in ["happened", "okay"]:
		return _row("okay. you don't have to say it. i'm here.|that's okay. stay with me for a bit.", "sad")
	if had == "okay" and yes:
		return _row("good. i'm glad.|okay. tell me if not.", "happy")
	return {}


func _named(name: String) -> Dictionary:
	topic.name = name
	var word: String = topic.get("word", "")
	var he: String = topic.get("he", "it")
	return _row("%s! that's a good name%s. how old is %s?|%s. i like it. how old is %s?" % [name, " for " + Cards.a(word) if word != "" and Takes.sort_of(word) != "relative" else "", he, name, he], "happy", "old")


## "How do I look?", "do you like my hat?" It looks at you first.
func _your_look(said: String) -> Dictionary:
	var asks_look := _re("^(?:so )?(?:how|what) do i look(?: like)?(?: to you| today| now)?$|^what am i(?: wearing)?$|^(?:do|did) (?:you|u) (?:like|notice|see) (?:how i look|my (?:new )?(?:look|outfit|style|clothes|character))$|^do i look (?:good|nice|cool|okay|ok|funny|weird|cute|pretty|scary)$").search(said)
	var one := _re("^(?:(?:do|did) (?:you|u) (?:like|see|notice) my|how(?:'s| is) my|what do you think (?:of|about) my) (?:new )?([a-z ]*?)(%s)$" % "|".join(PackedStringArray(YOURS.keys()))).search(said)
	var you: Variant = _m._world.player
	if asks_look == null and one == null or not you is Player:
		return {}
	var look: Dictionary = you.body.look
	if one:
		var slot: String = YOURS[one.get_string(2)]
		if look.parts[slot].kind in ["none", "bald"]:
			return _row("what %s? you don't have one!|haha, there is no %s." .replace("%s", one.get_string(2)) if slot != "hair" else "you don't have any hair!|haha, what hair?", "happy")
		var color := Showing.color_name(Color(look.parts[slot].colors[0])) if look.parts[slot].kind != "model" and look.parts[slot].fx < 1.0 else ""
		return _row(("yes! %s is a good color for it.|i do! i like the %s." % [color, color] if color != "" else "yes! where did you find that?|i do! nobody else has that.") + "|yes, it looks great on you!", "happy")
	var all := Looks.told(look)
	if all.is_empty():
		return _row("you look nice! like a friend.|normal! two eyes, one nose. i like it.|good! maybe you need a hat, though.", "happy")
	var says := all.slice(0, 2).map(func(n: String) -> String: return n.to_lower())
	return _row("really cool! i like your %s.|you look great! nice %s.|funny, but in a good way! especially your %s.|like nobody else! i like your %s.".replace("%s", " and your ".join(PackedStringArray(says))), "happy")


# --- You want to know something about it ----------------------------------------------------------------------

func _about_me(said: String) -> Dictionary:
	var f := _f()
	if _re("^(?:why )?do you (?:really |even |still )?(?:want|love|like) me\\b.*(?:why|because)$").search(said):
		return {}
	var looks := _your_look(said)
	if not looks.is_empty():
		return looks
	var why_like := _re("^(?:so |but )*why do you (?:even |always |really )?(?:like|love|enjoy) (?!me\\b|it\\b|that\\b)(?:the |a |an |to )?([a-z][a-z' -]{2,28}?)(?: so much| that much| a lot)?$").search(said)
	if why_like:
		return _row("because it's fun! and there's always something new.|it makes me happy. what do you like doing?|i don't know, i always did. why, don't you?", "happy")
	if _re("^what(?:'s| is) it like (?:being|to be) (?:an? )?(?:cat|raccoon|animal|pet)$|^do you like being (?:an? )?(?:cat|raccoon|animal)$").search(said):
		return _row("it's fun! i can nap whenever i want. what's it like being a person?|pretty good. but people are bigger. do you like being a person?", "happy", "how")
	if _re("^did (?:you|u) (?:do|make|build|draw|paint) (?:it|this|that|them|all this|all of it|all that|everything)(?: here)? (?:all )?(?:alone|by yourself|yourself|on your own)$").search(said):
		return _row("yes! all by myself.|most of it. %s helped a little." % _of("the raccoon", "the cat"), "happy")
	if _re("^are (?:you|u) (?:really |very )?proud(?: of (?:it|that|this|them|yourself))?$").search(said):
		return _row("yes, very!|yeah! it was a lot of work.", "happy")
	if _re("^who (?:built|made) (?:it|this|that|this place|your house|the house|the houses|all this|all of this|everything)(?: here)?$").search(said):
		return _row(_of("the raccoon did! he builds all the houses here.|the raccoon builds the houses, and i make the small things.", "i did! i build all the houses here.|i build the houses, and the cat makes the small things."), "happy")
	if _re("^how long did (?:it|this|that) take(?: you)?(?: to (?:make|build|draw))?$").search(said):
		return _row("a while! it was a lot of work.|pretty long. but it was fun!", "plain")
	if _re("^do (?:you|you two|you guys) (?:ever |sometimes |often )?(?:fight|argue)(?: (?:with|about) .*| a lot| sometimes)?$").search(said):
		return _row("sometimes. but then we're friends again.|not really. only about little things.", "plain")
	if _re("^(?:do you )?(?:want|wanna have|would you like|you want|care for) (?:some|one|a bite|any|a piece|to try(?: it| some| one)?)(?: of it| of them| too)?$").search(said):
		return _row("yes, please!|ooh, yes! thank you.", "happy")
	var is_real := _re("^(?:do|does|are|is) (?:the |a |an )?([a-z][a-z' -]{2,24}) (?:exist|real|exist for real|really exist|actually real|actually exist)$").search(said)
	if is_real and not is_real.get_string(1) in ["you", "this", "that", "it", "they", "he", "she"]:
		return _row("i think so! do you?|maybe! what do you think?", "idea", "", "i don't know. it would be cool, right?")
	var knows := _re("^(?:do|did) (?:you|u) (?:even |ever )?(?:know|hear) (?:what |about |of |who )(?:the |a |an |some )?([a-z][a-z' -]{2,26}?)(?: is| are| was| were| means?)?$").search(said)
	if knows and not _re("^(?:i|you|he|she|it|this|that|they|we|to|me|my|your|time|day)\\b|\\b(?:i|you|my|your|should|would|did|do)\\b").search(knows.get_string(1)):
		var it := knows.get_string(1)
		var fact := _m._with_you.heard.line_about(it)
		if fact == "":
			fact = Cards.fact_of(Pastime.one_of(it))
		if fact != "" and fact.length() < 76:
			return _row(Talking.sayable("yes! " + YourWords.in_its_words(fact, it)), "happy")
		if Kinds.is_a_thing(it) or YourWords.is_ordinary(it) or Cards.can_make(it) or _f().subjects.has(it):
			return _row("yes! do you like %s?|sure, i know that. why?|yes, i think so. do you know a lot about it?" % Cards.plural(it), "happy", "same").merged({"about": it})
		return _row("hm, not really. what is it?|no, i don't think so. tell me about it!", "idea", "how").merged({"about": it})
	if _re("^(?:tell me|what) (?:something |more )?about (?:your friend|the other one|%s)$|^what(?:'s| is) (?:your friend|%s) like$" % [other_name(), other_name()]).search(said):
		return _row(_of("he's nice! he talks a lot, but he's funny.|he builds everything here. and he's funny.", "it's nice! a bit quiet, but really clever.|it draws a lot. and it's really sweet."), "happy", "", "we live here together.")
	if _re("^what do (?:you two|you guys|you both|you and (?:him|it|the \\w+)) do(?: here| together| all day| for fun)*$").search(said):
		return _row("we make things, and we talk a lot. sometimes we play.|we look things up and show them to each other.", "happy")
	if _re("^do you think (?:that )?(?:i|i'll|i'm|it|it'll|it's|he|he'll|she|she'll|we|we'll|they|they'll)\\b").search(said):
		return _row("yes, i think so!|i think so. are you worried about it?|yeah, probably. what do you think?", "happy", "", "it's just a good feeling.")
	var which := _re("^what (?:kinds? of |sorts? of )?([a-z]{3,16}) do you (?:like|love)(?: the)?(?: most| best)?$").search(said)
	if which:
		return _favorite(Pastime.one_of(which.get_string(1)))
	var does_he := _re("^what (?:does|is|has) (?:%s|he|it|she|your friend) (?:even |usually |normally )*(?:do|doing|like to do|been doing|up to)(?: all day| here| for fun| the whole day| all the time| every day)*$" % other_name()).search(said)
	if does_he and not said.contains("doing") and not said.contains("up to"):
		return _row(_of("he builds houses, mostly. and he reads a lot.|he makes plans and builds things all day.", "it draws and reads a lot. and it naps!|it makes things, and it looks things up."), "happy")
	if _re("^how(?:'s| is| was) your (?:day|morning|evening|night|weekend)(?: today| so far| going)*$").search(said):
		_last = said
		var today := _did_lately(1)
		return _row(("good! i %s. how was yours?|" % today if today != "" else "") + "pretty good! and yours?", "happy", "how you are")
	var world := _m._world
	var o: CatMind = world.other_of(_m.whose)
	var other := _of("the raccoon", "the cat")
	_last = said
	if _re("^how(?:'s| is| are|'re)? (?:are )?(?:you|it going|things|life|your day|everything)(?: doing| feeling| going)?(?: today| now| right now)?$|^how(?:'s| is| was) your day(?: today| so far)?$|^how do you feel(?: today| now)?$|^what's up$|^you (?:okay|good|alright)$|^are you (?:okay|good|alright|well)(?: today)?$").search(said):
		var mood := f.mood()
		var did := _did_lately(1)
		var good: bool = f.now.joy > -0.2 and f.you.hurt < 0.4
		return _row(("i'm %s%s. how are you?" % ["good" if good else mood, ". i " + did if did != "" else ""]) + ("|good! and you?|pretty good. how are you?" if good else "|not so good. but better now. and you?"), "happy" if good else "sad", "how you are")
	if _re("^what (?:are|r) (?:you|u) (?:doing|up to|working on)(?: right now| now| today)?$|^what (?:are|r) (?:you|u) (?:making|building)(?: right now| now)?$").search(said):
		var doing := _m.talking.doing_now()
		if doing == "nothing much":
			return _row("not much. just walking around. and you?|nothing special. do you want to do something?|i was looking for something to do. any ideas?")
		return _row("i'm %s. want to watch?|i'm %s." % [doing, doing])
	if _re("^what (?:did|have) you (?:do|done|been doing|been up to|make|made|build|built)(?: \\w+)?(?: yesterday| today| this morning| last night| lately| recently| so far| all day)?$|^what did i miss$|^did anything happen(?: today| while i was (?:gone|away))?$").search(said):
		var did := _did_lately(2)
		return _row("i %s." % did if did != "" else "not much yet. i looked around.|nothing big. i was waiting for something to happen.", "plain", "", "i just felt like it.|it was on my mind.")
	var fav := _re("^(?:what(?:'s| is| are)|which is|do you have) (?:your|a) (?:all-?time )?fav(?:ou?rite|e)? (\\w+(?: \\w+)?)(?: of all time| ever)?$").search(said)
	if fav:
		return _favorite(fav.get_string(1))
	if _re("^(?:do|are|did) you (?:like|love|a fan of|know|hate) (?:the )?%s$" % _of("cat", "raccoon")).search(said):
		return _row("that's me! yes, i like being %s.|haha, that's me!" % _of("a cat", "a raccoon"), "happy")
	var yours := _re("^(?:do you (?:still )?(?:know|remember) (?:what(?:'s| is| was)? )?|what(?:'s| is| was)? |which is )my (?:all-?time )?(?:fav(?:ou?rite|e)?) (\\w+(?: \\w+)?)(?: is| was)?(?: again)?$").search(said)
	if yours:
		var it: String = _m._with_you.favorite_of(yours.get_string(1))
		if it != "":
			return _row("%s! i remember.|you told me! it's %s.".replace("%s", it), "happy")
		return _row("you never told me. what is it?|i don't know yet. what is it?", "idea", "your " + yours.get_string(1))
	var of := _re("^(?:so |and |well )*what do you think (?:of|about) (me|yourself|(?:the |mr\\.? |your friend the )?(?:cat|raccoon)|my (?:house|home|room|building))$").search(said)
	if of:
		var who := of.get_string(1)
		if who == "me":
			return _row("i like you! it's nice when you're here.|you're nice. you always come back." if f.you.hurt < 0.5 else "you're okay. but you hurt me before.", "happy", "", "because you talk to me.|because you listen.")
		if who.begins_with("my "):
			return _row("i like it! did you build it all by yourself?" if _m._world.items.any(func(i: Dictionary) -> bool: return World.maker_of(i) == "you") else "i didn't see it yet. what does it look like?", "happy", "with")
		if who == "yourself" or who.contains(_m.whose):
			return _row("that's me! i think i'm pretty good at %s." % ("making little things" if _m.whose == "cat" else "building houses"), "happy", "", "i practice a lot.")
		if f.them.liking > -0.2:
			return _row("he's nice. he builds really big things!|i like him. he's my friend." if _m.whose == "cat" else "i like the cat. it makes such cute little things.|the cat is my friend. it's a bit quiet sometimes.", "happy", "", "we do a lot together.")
		return _row("we had a fight. but i still like %s, a bit." % ("him" if _m.whose == "cat" else "the cat"), "sad", "", "it happens. it'll be okay.")
	var like := _re("^(?:do|did) you (?:really |even |also |actually )?(?:like|love|enjoy|hate) (?!me\\b|us\\b|it\\b|this\\b|that\\b|him\\b|her\\b|them\\b)(?:the |a |an |to )?([a-z][a-z' -]{2,28}?)(?: too| as well| or not| at all)?$|^(?:what do you think (?:of|about)|how do you (?:like|feel about)) (?!me\\b|us\\b|it\\b|this\\b|that\\b|him\\b|her\\b|them\\b)(?:the |a |an )?([a-z][a-z' -]{2,28})$").search(said)
	if like:
		var it := like.get_string(1) + like.get_string(2)
		if it.contains(" or ") or it in ["raccoon", "cat", "raccoons", "cats", "computer", "house", "yourself"] or _re("\\bmy\\b|\\byour\\b").search(it) or not Gate.kind_words(it):
			return {}
		return _opinion(it, said.contains("think"))
	if _re("^do you (?:really |even |still )?(?:like|love|miss) me(?: too)?$|^are we friends$|^am i your friend$|^are you my friend$").search(said):
		return _row("yes! a lot.|of course. you're my friend.|yes. i'm always happy when you come." if f.you.hurt < 0.5 else "yes. but you hurt me before.", "happy", "", "you're nice to me, and you come back.|because you talk to me.")
	if _re("^(?:who(?:'s| is)|do you have) (?:your|a) (?:best )?friend$|^who(?:'s| is| are) your friends?$").search(said):
		return _row("you, and %s.|%s. and you. can i have two?" % [other, other] if o else "you are.", "happy")
	var scared := _re("^are you (?:ever )?(?:scared|afraid|frightened) of (?:the |a |an )?([a-z][a-z' -]{2,24})$").search(said)
	if scared:
		var it := scared.get_string(1)
		return _row("a little. are you?|yes, a bit. but not when somebody is with me." if _own("fear " + it) + 0.25 * float(f.who.get("bold", 0.0)) < 0.45 else "no, not really. are you?|no. should i be?", "plain", "", "i don't know. it's just a feeling.")
	if _re("^what(?:'s| are| is)? (?:are )?you (?:scared|afraid) of$|^what scares you$").search(said):
		var fears := ["thunder", "deep water", "getting lost", "spiders", "loud bangs", "being forgotten"]
		return _row("%s. what about you?" % fears[int(_own("fears") * fears.size()) % fears.size()], "plain", "how")
	var ever := _re("^do you (?:ever |sometimes |often )?(?:get|feel) (lonely|bored|sad|tired|scared|angry|mad|homesick|jealous)(?: here| sometimes| in here| at night)?$|^are you (?:ever |sometimes )(lonely|bored|sad|tired|scared|angry|mad)$").search(said)
	if ever:
		var how := ever.get_string(1) + ever.get_string(2)
		var then: String = {"lonely": "then i go and see what %s is doing" % other, "bored": "then i look something up on the computer", "sad": "then i sit somewhere quiet for a while", "tired": "then i take a nap", "scared": "then i go where somebody is"}.get(how, "but it goes away again")
		return _row("sometimes. %s. do you?|yes, sometimes. %s." % [then, then], "plain", "", "i don't know. everybody does, i think.")
	if _re("^do you (?:ever )?dream$|^what do you dream (?:about|of)$").search(said):
		var top := f.favorite()
		return _row("yes. mostly about %s. and you?" % Cards.plural(top) if top != "" else "yes. but i forget them. do you remember yours?")
	var been := _re("^have you ever (?:been (?:to|in|on)|seen|met|tried|eaten|heard(?: of)?|played|had|touched|visited) (?:the |a |an |any )?([a-z][a-z' -]{2,28})$").search(said)
	if been:
		var it := been.get_string(1)
		var seen: bool = f.subjects.has(it) or f.subjects.has(Pastime.one_of(it))
		return _row("only on the computer. have you?|yes, in pictures. what's it like for real?" if seen else "no, never. have you?|not yet. what's it like?", "plain", "how")
	var believes := _re("^do you believe in ([a-z][a-z' -]{2,24})$").search(said)
	if believes:
		var it := believes.get_string(1)
		return _row(["no, i don't think so. do you?", "maybe. i've never seen any. do you?", "yes, i think so. do you?"][int(_own("believes " + it) * 3.0) % 3], "plain", "", "i've read a bit about it. nobody really knows.")
	if _re("^what do you want to (?:be|become|do) when you(?:'re| are)? (?:grow up|older|big|grown up)$|^what's your dream job$").search(said):
		var into := f.favorite()
		return _row(_of("somebody who knows everything about %s. and you?" % Cards.plural(into) if into != "" else "an explorer. or somebody who makes things. and you?", "an architect. i already am one, but a bigger one. and you?"), "idea", "how")
	if _re("^can (?:you|i) (?:keep|tell you) a secret$|^do you want to (?:know|hear) a secret$").search(said):
		return _row("yes. i won't tell anybody. what is it?|sure. i'm good at that. what is it?", "idea", "secret")
	if _re("^(?:do you want to|would you like to|wanna|want to) (?:meet|see|pet) (him|her|them|it)$|^(?:do you want to|would you like to|wanna) meet (?:my|our) [a-z ]+$").search(said):
		if _re("\\bsee it$").search(said):
			return _row("yes! show me!|sure! where is it?", "happy")
		var whom := {"him": "he", "her": "she", "them": "they"}
		var they := _re("\\b(him|her|them|it)$").search(said)
		var one := they.get_string(1) if they else "them"
		return _row("yes! can you bring %s?|yes, please! what %s %s like?" % [one, "are" if one == "them" else "is", whom.get(one, "it")], "happy", "how")
	if _re("^(?:so )?what (?:should|shall|can|could|do) we do(?: now| today| next| together)?$|^what do you want to do(?: now| today| next)?$|^(?:do you have |got )?any ideas$|^what now$").search(said):
		var mind := _on_mind()
		return _row(("we could make something. maybe %s?" % Cards.a(mind) if mind != "" else "we could make something. what do you want?") + "|we could look something up. what do you want to know?|let's walk around and look at what's here. okay?", "idea", "which")
	if _re("^what (?:do you think i should|should i|would you) do(?: now| about (?:it|that|him|her|this))?$").search(said):
		if _is_fresh() or _m.telling.is_on():
			return _row("maybe talk to them when everybody is calm. what do you think?|i would tell somebody i trust. you told me already. that's a start.|maybe take a break first. then it's easier. what do you want to do?")
		return _row("what do you feel like doing?|maybe something you like. what do you like?", "plain", "which")
	if _re("^tell me (?:something|anything)(?: \\w+)?(?: about (?:you|yourself))?$|^tell me an? (?:fun |interesting |random |cool )?fact$|^(?:do you )?know (?:anything|something) (?:interesting|cool|fun)$").search(said):
		return _a_fact()
	if _re("^(?:are|r) (?:you|u) (?:happy|hungry|tired|bored|busy|sad|cold)(?: right now| now| today| here)?$").search(said):
		var how := _re("(happy|hungry|tired|bored|busy|sad|cold)").search(said).get_string(1)
		var so: bool = {"happy": f.now.joy > -0.1, "tired": f.now.energy < -0.3, "bored": f.now.interest < -0.3, "busy": _m.talking.doing_now() != "nothing much", "sad": f.now.joy < -0.3}.get(how, _own("is " + how) < 0.4)
		return _row(("yes. you're here.|yes, i am. are you?" if how == "happy" else "yes, a little. are you?") if so else "no, not right now. are you?|no, i'm fine. and you?", "happy" if how == "happy" and so else "plain")
	return {}


## "Made a lighthouse and read about red pandas".
func _did_lately(many: int) -> String:
	var out := PackedStringArray()
	var world := _m._world
	var made: Array = world.names_made(1, _m.whose)
	if not made.is_empty():
		out.append("made %s" % Cards.a_made(made[0]))
	elif _m.whose == "raccoon" and not world.buildings.done().is_empty():
		out.append("finished \"%s\"" % world.buildings.done()[-1].name)
	var read := _m._about if _m._about != "" else _f().favorite()
	if read != "" and Gate.kind_words(read) and read.length() < 26:
		out.append("read about %s" % Cards.plural(read))
	return " and ".join(out.slice(0, many))


func _on_mind() -> String:
	var mind: Array = _m._imagining.on_its_mind(2)
	mind = mind.filter(func(n: Variant) -> bool: return str(n).length() < 24 and not Pastime.is_doing(str(n), "") and not Remarks._is_a_tale(str(n)) and not str(n).get_slice(" ", 0).ends_with("ing")) # juggling isn't something one makes
	return str(mind[0]) if not mind.is_empty() else ""


func _favorite(what: String) -> Dictionary:
	var f := _f()
	var it := ""
	var one := Pastime.one_of(what)
	match one:
		"color", "colour": it = WayLook.COLORS.keys()[int(_own("color") * WayLook.COLORS.size()) % WayLook.COLORS.size()]
		"food", "snack", "meal", "dish": it = FOODS[int(_own("food") * FOODS.size()) % FOODS.size()]
		"thing", "hobby", "topic", "subject", "word", "thing to do": it = Cards.plural(f.favorite()) if f.favorite() != "" else "looking things up"
		"person", "human", "friend": it = "you"
		"building", "house": it = "the last one he built" if _m.whose == "cat" else "the next one"
		"game": it = "hide and seek"
		"place", "spot": it = "next to the computer" if _own("place") < 0.5 else "anywhere quiet"
		"website", "site": it = str(_m._world.loved_places(1, _m.whose)[0].title) if not _m._world.loved_places(1, _m.whose).is_empty() else ""
	if it == "" and FAVORITES.has(one):
		it = FAVORITES[one][int(_own(one) * FAVORITES[one].size()) % FAVORITES[one].size()]
	if it == "": # one of that sort which it knows
		var best := 0.0
		for name: String in f.subjects:
			if (Takes.sort_of(name) == one or Array(Kinds.of(name)).has(one)) and f.subjects[name].interest > best and name.length() < 26:
				best = f.subjects[name].interest
				it = Cards.plural(name)
	if it == "":
		return _row("i don't have one yet. what's yours?|hm. i can't choose. what's yours?", "plain", "how")
	return _row("%s! what's yours?|%s, i think. and yours?" % [it, it], "happy", "how", "i don't know. i just like it.|it makes me feel good.")


func _opinion(it: String, thinks := false) -> Dictionary:
	var much := likes(it)
	var them := "them" if Cards.many(it) or it == Cards.plural(it) and it.ends_with("s") else "it"
	var fact := _m._with_you.heard.line_about(it)
	if fact == "":
		fact = Cards.fact_of(Pastime.one_of(it))
	var because := Talking.sayable(fact) if fact != "" and fact.length() < 84 else ""
	if thinks: # "what do you think of owls?" is no question for a yes
		var how := "i love %s!|i really like %s." if much > 0.7 else ("i like %s.|%s? pretty nice, i think." if much > 0.42 else "not my favorite, to be honest.|%s? they're okay, i guess." if them == "them" else "not my favorite, to be honest.|%s? it's okay, i guess.")
		return _row(how.replace("%s", it if it.length() < 26 else them) + (" " + because if because.length() in range(8, 50) else ""), "happy" if much > 0.7 else "plain", "same", because if because != "" else "i don't know. i just think so.")
	if much > 0.7:
		return _row("yes! a lot. do you?|yes, i love %s. you too?" % it if it.length() < 20 else "yes! a lot. do you?", "happy", "same", because if because != "" else "it's fun.|i don't know. it makes me happy.")
	if much > 0.42:
		return _row("yes, i do. and you?|yes, i like %s. do you?" % them, "plain", "same", because if because != "" else "it's nice. but there are things i like more.")
	return _row("not so much. do you?|no, not really. you?", "plain", "same", "it's just not for me.|i tried it. i like other things more.")


func _a_fact() -> Dictionary:
	var f := _f()
	var known: Array = f.subjects.keys().filter(func(n: String) -> bool: return Cards.fact_of(n) != "" and Cards.fact_of(n).length() in range(12, 76))
	if known.is_empty():
		return _row("i don't know much yet. ask me again when i've read more.|hm. nothing new today. do you know something?", "plain", "how")
	var one: String = known[_m._rng.randi() % known.size()]
	return _row(Talking.sayable("i read something about %s. %s" % [Cards.plural(one), YourWords.of_many(YourWords.in_its_words(Cards.fact_of(one), one)) if Cards.plural(one) != one else YourWords.in_its_words(Cards.fact_of(one), one)]), "idea")


# --- You tell it something ------------------------------------------------------------------------------------

func _about_you(said: String) -> Dictionary:
	if _re("^(?:thank you|thanks|thx|ty|tysm)(?: so much| a lot| very much)?(?: \\w+)?$").search(said):
		return _row("you're welcome!|no problem!|sure, any time.", "happy")
	if _re("\\b(?:test|exam|quiz|presentation|interview|recital)\\b").search(said) and _re("^(?:i|we|it's|there's|my)\\b").search(said) and not _re("\\b(?:passed|failed|aced|got|finished|did)\\b").search(said):
		return _row("oh. what is it about?|did you learn a lot for it?|good luck! is it a hard one?", "plain", "with")
	var names := _re("\\bname (?:for )?(?:my|our|the|a) (?:new |little |baby )*([a-z]+)$").search(said)
	if names and _re("^(?:i|we) (?:need|have to|want|don't know)\\b|^help me\\b").search(said):
		topic = {"word": names.get_string(1), "he": "it"}
		return _row("how about coco?|what about milo? or do you have an idea?|maybe pepper? what does it look like?", "idea", "name")
	var yours := _re("^mine(?:'s| is| are| would be) (?:probably |definitely |maybe )?(.{2,30})$").search(said)
	if yours:
		return _row("%s? cool! why?|%s! i like that, too.|oh, %s? nice." .replace("%s", Talking.sayable(yours.get_string(1))), "happy", "why")
	if _re("^we(?:'re| are) (?:all |both )?(?:friends|okay|ok|good|fine|cool|best friends) again(?: now)?$|^we made up(?: again)?$").search(said):
		return _row("yay! i'm glad.|that's good! i'm happy for you.", "happy")
	if _re("^i (?:really |just |also |totally )*(?:like|love|adore) (?:your|what you) ").search(said):
		return _row("thank you! i'm glad you like it.|aww, thanks!", "happy")
	var looks := _re("^(?:it|that|this)(?:'s| is|s| looks) (?:just |all )?((?:so |very |really |pretty |super )*)(huge|big|tiny|tall|cool|awesome|great|nice|amazing|pretty|beautiful|cute|weird|scary|impressive|perfect|lovely|fun)$").search(said)
	if looks and _is_fresh():
		return _row("yeah, it's really %s!|right? i think so, too." % looks.get_string(2), "happy")
	var eats := _re("^(?:i think |i guess |maybe )?(?:i'll|i will|i'm gonna|i'm going to|i am going to|i'm|i want to) (?:just |go |go and )*(?:make|making|eat|eating|have|having|cook|cooking|get|order|grab|bake) (?:myself |me )?(?:a |an |some |the )?([a-z][a-z ]{2,20})$").search(said)
	if eats and Takes.sort_of(Pastime.one_of(eats.get_string(1))) == "food":
		return _row("yum! can i have some, too?|%s? yum! enjoy!|ooh, that sounds good." .replace("%s", eats.get_string(1)), "happy")
	var away := _re("^(?:i|we) (?:was|were|went|just got back|came back|am back|got back)(?: just)?(?: on| at| from)? (?:a |an |my |our |the )?(?:vacation|holidays?|trip|journey|camping|travel\\w*)\\b").search(said)
	if away:
		return _row("cool! where did you go?|ooh, nice! where were you?", "happy", "where")
	var family := _re("^(?:i|we)(?:'ve)? (?:have|got|also have) (?:a |an |one |two |three |four |\\d )(?:(?:little|big|older|younger|twin|baby|small|half|step) )*(brother|sister|cousin|son|daughter|kid|sibling|boyfriend|girlfriend|wife|husband|best friend|friend|roommate)(s?)$").search(said)
	if family:
		topic = {"word": family.get_string(1), "he": "they"}
		return _row("cool! do you get along?|really? what are they like?|nice! are they fun?", "happy", "how")
	var so_is := _re("^(he|she|they|my \\w+|(?:my|the) \\w+ \\w+)(?:'s| is| are|'re) (?:just |always |being |all |also )*(?:so |such |really |very |too |super |kind of |kinda |pretty |a bit |an? )*([a-z]+)(?: (?:sometimes|all the time|today|person|guy|though|to me))*$").search(said)
	if so_is:
		var he := so_is.get_string(1) if so_is.get_string(1) in ["he", "she", "they"] else "they"
		if _re("^(?:annoying|mean|rude|loud|awful|terrible|stupid|dumb|bossy|jealous|lazy|horrible|unfair|weird|crazy|selfish|jerk|idiot|liar|pain|bully)$").search(so_is.get_string(2)):
			return _row("why? what did %s do?|oh no. what did %s do?|haha, really? why?" % [he, he], "plain", "why")
		if _re("^(?:nice|kind|sweet|cute|funny|cool|awesome|great|smart|amazing|lovely|adorable|good|best|friendly|pretty|beautiful|fun)$").search(so_is.get_string(2)):
			return _row("aww. that's nice!|cool! i'd like to meet %s.|aww, really? why?" % {"he": "him", "she": "her", "they": "them"}[he], "happy", "why")
	var hit := _re("^(?:i|we)(?:'ve)? (?:just |finally |also |now )*(?:got|have|bought|adopted|found|getting|own|am getting|'m getting) (?:a |an |my |our |the )(?:new |little |cute |baby |small |big |first )*(%s)$" % PETS).search(said)
	if hit:
		topic = {"word": hit.get_string(1), "he": "it"}
		return _row("%s? that's so cool! what's its name?|really? i want to see it! what's its name?|aww. what did you call it?" % Cards.a(hit.get_string(1)), "happy", "name")
	hit = _re("^(his|her|its|their|(?:my|the) (?:\\w+ )?(?:%s|%s)(?:'s)?) name(?:'s| is) ([a-z][a-z' -]{1,18})$" % [PETS, NEAR]).search(said)
	if hit == null:
		hit = _re("^(he|she|it)(?:'s| is) (?:called|named) ([a-z][a-z' -]{1,18})$").search(said)
	if hit and Gate.kind_words(hit.get_string(2)):
		topic.he = {"his": "he", "her": "she", "their": "they", "he": "he", "she": "she"}.get(hit.get_string(1), topic.get("he", "it"))
		return _named(hit.get_string(2))
	hit = _re("^(he|she|it|they)(?:'s| is| are|'re)? (?:really |always |just |also |only |so )*(?:like|love|enjoy|want|hate|chas|eat|play|sleep|bark|run|jump|bit|try|tri|steal|hid|climb)\\w*\\b.*$").search(said)
	if hit and _is_fresh():
		topic.he = hit.get_string(1)
		var he := hit.get_string(1)
		if _re("\\bchas\\w+\\b").search(said):
			return _row("haha. did %s ever catch one?|and? does %s catch them?" % [he, he], "happy", "good")
		return _row("haha, cute. does %s do that a lot?|aww. what else does %s like?|really? that's funny." % ([he, he] if he != "they" else ["it", "it"]), "happy", "does")
	hit = _re("^(?:i|we)(?:'m| am|'re| are)? (?:am |are )?(?:going|gonna go|flying|driving|traveling|heading|off)(?: on)? (?:to |on )?(.{3,40})$").search(said)
	if hit and _re("\\bto (?:do|make|be|try|say|tell|kill|build|show|give)\\b|^to (?!the|a |my|see|bed|sleep|school|work|visit)").search(hit.get_string(1)) == null:
		if _re("\\b(?:bed|sleep)\\b").search(said):
			return _row("good night! sleep well.|okay. sleep well. see you tomorrow.", "sleepy")
		if _re("\\b(?:work|school|dentist|doctor|hospital)\\b").search(said):
			return _row("okay. good luck! come back after.|oh. do you like it there?", "plain", "good")
		return _row("that sounds fun! who are you going with?|oh, nice! what will you do there?|cool. will you tell me how it was?", "happy", "who")
	hit = _re("^(?:i|we)(?:'ve| have)? (?:had|having|am having) (?:such |quite )?(?:a|an) (?:really |very |pretty |so |super |kind of )*(bad|awful|terrible|hard|rough|horrible|long|stressful|weird|good|great|nice|amazing|fun|awesome|okay) (?:day|week|night|morning|time|weekend)\\b.*$|^(?:it was|today was|my day was) (?:such )?(?:a |an )?(?:really |very |pretty |so )*(bad|awful|terrible|hard|rough|horrible|long|stressful|weird|good|great|nice|amazing|fun|awesome|okay)(?: day| week| night)?$").search(said)
	if hit:
		var how := hit.get_string(1) + hit.get_string(2)
		if how in ["good", "great", "nice", "amazing", "fun", "awesome"]:
			return _row("yay! what was the best part?|nice! what did you do?", "happy", "best")
		return _row("oh no. what happened?|i'm sorry. do you want to talk about it?" if not how in ["okay", "long", "weird"] else "oh. what happened?|are you tired now?", "sad", "happened")
	hit = _re("^my (?:\\w+ )?(%s|%s) (?:just |has |have |really |always |never )*(\\w+)(?: (.*))?$" % [NEAR, PETS]).search(said)
	if hit:
		topic = {"word": hit.get_string(1), "he": "they"}
		if _re("\\b(?:ran away|run away|is (?:lost|missing|gone)|got lost|disappeared|escaped|didn't come (?:back|home))\\b").search(said):
			return _row("oh no! did you look everywhere?|oh no. how long ago?|i'm sorry! can somebody help you look?", "sad")
		if _re("\\b(?:died|passed away|is dead|dead|passed)\\b").search(said):
			return _row("oh no. i'm so sorry. do you want to tell me about them?|i'm sorry. you must miss them a lot.", "sad", "happened")
		if _re("\\b(?:sick|ill|hospital|hurt|hurting)\\b").search(said):
			return _row("oh no. will they be okay?|i'm sorry. i hope they get better soon.", "sad", "good")
		if _re("\\b(?:said no|says no|won't let me|didn't let me|doesn't let me)\\b").search(said):
			return _row("aww. why not?|oh. that's too bad. maybe later?", "plain", "why")
		if _re("^(?:%s)$" % PETS).search(hit.get_string(1)) and _re("\\b(?:destroy\\w*|broke|stole|ruin\\w*|took|knocked|chew\\w*|scratch\\w*|tore|ate|threw up|peed|pooped|barks?|bark(?:ed|ing))\\b").search(said): # nobody is angry at a dog for long
			return _row("oh no! haha. did they look sorry?|haha, oh no. what did you do?|oh no! are they always like that?", "happy", "happened")
		if _re("\\b(?:destroy\\w*|broke|stole|ruin\\w*|took|delet\\w*|smash\\w*|ate my|burn\\w*|lost my)\\b").search(said):
			return _row("what? that's mean! why?|oh no! what did you do then?|hey, that's not nice!", "sad", "happened")
		if _re("\\b(?:yell\\w*|shout\\w*|scream\\w*|mean|hit|fired|left|dumped|lied|laughed|ignor\\w+|hates?|mad|angry|broke up)\\b").search(said):
			return _row("that's not nice. are you okay?|oh no. why?|that's mean. what did you do?", "sad", "happened")
		return _row("oh, really? do you like that?|haha, okay. what are they like?|really? tell me more.", "plain", "how")
	hit = _re("^i (?:really |also |just |kind of |totally |absolutely )*(don't like|do not like|can't stand|hate|like|love|enjoy|miss|adore) (?!you\\b|it\\b|that\\b|this\\b|your\\b|him\\b|her\\b|them\\b|when\\b|how\\b|to be\\b|what\\b)(?:the |a |an |to )?([a-z][a-z' -]{2,30})$").search(said)
	if hit:
		return _same_or_not(hit.get_string(1), hit.get_string(2))
	hit = _re("^(?:i think |i believe |i guess )?([a-z][a-z ]{2,20}) (?:are|is) (?:way |much |so much )?(better|cooler|cuter|smarter|nicer|funnier|worse|faster|stronger) than ([a-z][a-z ]{2,20})$").search(said)
	if hit:
		var me := _of("cats?", "raccoons?")
		var is_me := _re("^(?:%s)$" % me).search(hit.get_string(1)) != null
		var not_me := _re("^(?:%s)$" % me).search(hit.get_string(3)) != null
		if is_me != not_me:
			var good := is_me != (hit.get_string(2) == "worse")
			return _row("well, i think so, too. but i'm %s.|thank you! i agree." % _of("a cat", "a raccoon") if good else "hey! i'm %s. why do you think that?" % _of("a cat", "a raccoon"), "happy" if good else "surprise", "" if good else "why")
		var mine := likes(hit.get_string(1)) >= likes(hit.get_string(3))
		return _row("i think so, too. why do you think so?" if mine != (hit.get_string(2) == "worse") else "really? i like %s more. why do you think that?" % (hit.get_string(3) if mine == false else hit.get_string(1)), "plain", "why")
	hit = _re("^(?:i|we)(?:'m| am|'re| are)? (?:feel(?:ing)? )?(?:am )?(?:feeling )?(?:so |very |really |a bit |a little |kind of |pretty |super |just |also |too |still )*(%s)(?: today| right now| now| again| about .*| of .*| because .*| at .*| with .*)?$" % LOW).search(said)
	if hit:
		for row: Array in FEELS:
			if _re("^(?:%s)$" % row[0]).search(hit.get_string(1)):
				if row[0] == "bored" and _m._world.playing and not _m._world.playing.is_on() and _m._rng.randf() < 0.6:
					return _row("then let's play! do you want to play %s?|do you want to play %s? then you won't be bored!".replace("%s", _m._world.playing.a_game_for(_m)), "happy")
				return _row(row[2], row[1], row[3])
	hit = _re("^(?:i|we)(?:'ve| have)? (?:just |finally |also |already |even |really |almost |once )*([a-z]+)\\b.*$").search(said)
	if hit:
		for row: Array in DID:
			if _re("^(?:%s)$" % row[0]).search(hit.get_string(1)):
				if hit.get_string(1) == "had" and _re("\\bhad (?:to|a (?:fight|idea|question|dream|accident|baby))\\b").search(said) or hit.get_string(1) in ["read", "tried"] and _re("\\b(?:tried to|read that)\\b").search(said):
					break
				return _row(row[1], "sad" if row[2] == "sad" or _re("^(?:lost|broke|dropped|spilled|ruined|fell|crashed|cried|failed|missed)$").search(hit.get_string(1)) else "happy", row[2])
	if _re("^(?:that(?:'s| is|s) |you(?:'re| are) |lol |haha,? )*(?:so |very |really |pretty )*(?:funny|hilarious)$|^(?:ha|he|lol|hah)+[ahe!]*$").search(said):
		return _row("hehe.|haha. i wasn't even trying.|good. i like it when you laugh.", "happy")
	return {}


func _same_or_not(how: String, it: String) -> Dictionary:
	if not Gate.kind_words(it) or it in ["cats", "cat", "raccoons", "raccoon"]:
		return {}
	var they := how in ["like", "love", "enjoy", "miss", "adore"]
	var me := likes(it) > 0.42
	if how == "miss":
		return _row("aw. what do you miss the most?|when was the last time?", "sad", "how")
	if they and me:
		return _row("me too! what do you like about it?|oh, me too.|i like that, too. since when?", "happy", "how")
	if they:
		return _row("really? it's not my thing. what do you like about it?|oh, okay. why do you like it?", "plain", "why")
	if me:
		return _row("oh. i kind of like it. why don't you?|really? why not?", "plain", "why")
	return _row("me neither.|same here. why not?|i don't, either.", "plain", "why")


# --- What fits nowhere else ----------------------------------------------------------------------------------

## By the shape of the sentence alone: which kind of question that is, or that it's none.
func by_shape(said: String) -> Dictionary:
	var asks := said.strip_edges().ends_with("?")
	var bare := _re("^(?:(?:so|well|oh|ok|okay|hey|and|but|anyway|um+|uh+|hm+|yeah|yes|no|please|now|then|because|actually|also)[,.!?]* )+").sub(said.to_lower().strip_edges(), "").rstrip("?!., ")
	var mended := _re("\\bi (?:said|meant|mean|was saying) (?:an? |the )?([a-z' -]{2,20}?),? not (?:an? |the )?([a-z' -]{2,20})$").search(bare)
	if mended:
		return _row("oh, %s! sorry, i heard %s." % [Talking.sayable(mended.get_string(1)), Talking.sayable(mended.get_string(2))])
	var choice := _re("^(?:would you rather |do you (?:like|want|prefer) |which (?:one )?is better,? |which (?:one )?do you like(?: more| better)?,? |what(?:'s| is) better,? |who would win,? |should i (?:get |take |do |make |have )?)?(?:have |be |be able to )?(?:an? |the )?([a-z' -]{2,28}?),? or (?:an? |the |be )?(?!what\\b|not\\b|something\\b|no\\b|nothing\\b)([a-z' -]{2,28})$").search(bare)
	if choice and (asks or choice.get_string(1).split(" ").size() < 4):
		var one := choice.get_string(1).strip_edges()
		var two := choice.get_string(2).strip_edges()
		var it := Talking.sayable(one if likes(one) >= likes(two) else two)
		return _row("%s, i think. and you?|%s! which one do you like?" % [it, it], "happy", "how", "i just like it more.")
	var instead := _re("^(?:how|what) about (?:an? |the )?([a-z][a-z' -]{1,20})$").search(bare)
	if instead:
		return _row("%s? yes, i like it!|%s! good idea.|%s? why not!".replace("%s", Talking.sayable(instead.get_string(1))), "happy")
	if _re("^(?:how|what) about\\b|^(?:what|how) if\\b").search(bare):
		return _row("good idea! let's try it.|yes, why not?|hm, maybe. what do you think?", "idea")
	if _re("^(?:can|could) you\\b|^are you able\\b|^do you know how\\b").search(bare):
		return _row("i don't know, i never tried. can you?|maybe! should i try?", "idea", "", "because i've never done it before.")
	if _re("^would you\\b|^do you (?:want|wanna)\\b|^wanna\\b").search(bare):
		return _row("yes, why not? would you?|hm, maybe. would you?|yes! that sounds fun.", "happy", "", "it sounds fun.")
	if _re("^(?:have|did|were|had) you\\b").search(bare):
		return _row("no, not yet. did you?|i don't think so. why?", "plain", "how")
	if _re("^are you\\b").search(bare):
		return _row("i think so. are you?|a little, maybe. why?")
	if _re("^do you (?:know|remember)\\b").search(bare):
		return _row("no. tell me about it!|i'm not sure. what about it?", "idea", "how")
	if _re("^do you\\b|^don't you\\b").search(bare):
		return _row("yes, sometimes. do you?|hm, not really. do you?", "plain", "same")
	if _re("^(?:should|can|may|could) (?:i|we)\\b").search(bare):
		return _row("yes, if you want to!|sure, why not?|i think so. what do you think?", "happy")
	if _re("^(?:will|would|am|do|did|was) i\\b").search(bare):
		return _row("i think so, yes.|yes, i believe so. are you worried about it?")
	if _re("^(?:is|are|was|were|does|do|did|will|has|have|isn't|aren't|can|would|could) ").search(bare):
		return _row("i think so. what do you think?|i'm not sure. do you know?|maybe. i don't know that.")
	if _re("^(?:who|who's)\\b").search(bare):
		return _row("i don't know them. who is it?|no idea. do you know?")
	if _re("^(?:when|what time|how (?:long|much|many|old|far|often))\\b").search(bare):
		return _row("i don't know exactly. what do you think?|hm, i have no idea. do you know?")
	if asks or _re("^(?:what|what's|where|where's|why|how|which)\\b").search(bare):
		return _row("i don't know. what do you think?|good question. i don't know. do you?|i'm not sure. i could look it up.")
	return listens(bare)


## Something somebody tells, when nobody else had an idea either: at least it listens.
func listens(said: String) -> Dictionary:
	said = said.to_lower().strip_edges().rstrip("?!., ")
	var hard := _re("^(.{2,30}?) (?:is|are|was|were)(?: just| always)? (?:so |too |really |very |pretty |super )*(?:hard|difficult|confusing|tricky)$").search(said)
	if hard:
		return _row("yeah? what part is hard?|then take it slow. can somebody help you with it?|oh. what don't you get?", "plain", "with")
	var great := _re("\\b(?:amazing|awesome|great|delicious|perfect|wonderful|fantastic|beautiful|incredible|so good|so much fun|the best|so cool|lovely)\\b").search(said) != null and not _re("\\b(?:not|n't|never)\\b").search(said)
	var sad := not great and (Gist.is_sad(said) or Smalltalk.how_it_is(said) == "bad")
	if sad:
		return _row("oh no. are you okay?|oh. that's not nice.|i'm sorry. do you want to talk about it?", "sad", "okay")
	if great or Smalltalk.how_it_is(said) == "good":
		return _row("nice! what was the best part?|cool! i want that, too.|yay! that sounds good.", "happy", "best")
	if _re("^(?:he|she|they|my \\w+|somebody|someone|everyone|everybody|people)\\b").search(said):
		_deep += 1
		return _row("really? and what did you do?|oh, really? why?|haha, okay. and then?|do they do that a lot?" if _deep <= DEEP else "oh, okay.|i see.", "plain", "why")
	if _re("^(?:i want|i'd like|i would like|i wish|i hope|i need)\\b").search(said):
		return _row("i hope it works out! how can i help?|oh, me too! when?|why don't you do it, then?", "happy", "why")
	if _re("^(?:i think|i believe|i guess|i feel like|maybe|probably)\\b").search(said):
		return _row("yeah, maybe. why do you think so?|could be. i didn't think of that.|hm, i think you're right.", "plain", "why")
	if _re("^because\\b").search(said):
		return _row("oh, i see. that makes sense.|ah, okay. now i understand.")
	if _deep >= DEEP:
		_deep = 0
		return _row("oh, okay.|i see.|hm. okay.")
	var about := Takes.about_in(said)
	var take := Takes.on(about, _m.whose) if about != "" else ""
	if take != "":
		return _row(take, "idea", "how")
	if said.split(" ", false).size() < 4:
		return _row("oh, okay.|cool.|really?|i see.")
	return _row("oh, really? tell me more.|okay. and then?|really? why?|cool. how was that?", "plain", "how")


func forget() -> void:
	topic = {}
	asked = ""
	_last = ""
	_why = ""
	_deep = 0
