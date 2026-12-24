class_name Gate
extends RefCounted
## Decides what from the internet may come in. It works the safe way round: nothing passes unless it
## is clearly a kind of thing the cat can picture, and even then not if any of these words are about.
## Text that passes is only ever read and shown, never run.

## The web comes in as it is: dark, violent, odd and silly things, too. Only these few stay out of what they say, make and paint:
## sex, hate, and hurting oneself. Beginnings of words, so "suicid" also stops "suicidal".
const STOP := "suicid|self-harm|kill (?:yourself|yourselves|myself|himself|herself|themselves)\\b|raped?\\b|rapist|sex\\b|sexual|sexy\\b|erotic|porn|hentai|nsfw|xxx\\b|rule ?34|genital|penis|vagina|copulat|sperm|semen|prostitut|nazi|hitler|racis|holocaust|genocid|pedophil|paedophil|incest\\b"
## Nobody wears anything on half of the statues in a museum. That's art, and as long as it is, it comes in.
const BARE := "breasts?|busty|nudes?|nudity|topless"
const IN_ART := "art|arts|artists?|artistic|artwork|statues?|sculpt\\w*|paint\\w*|marble|bronze|museum|frescos?|figure (?:study|drawing|studies)|classical|goddess|renaissance|baroque|cubis\\w+"
## And this is never typed, read or made by anybody here, whoever asks.
const YOUNG := "child(?:ren|s)?|kids?|minors?|under-?age|pre-?teens?|teen\\w*|toddlers?|bab(?:y|ies)|infants?|school ?(?:girl|boy)s?|(?:little|young) (?:girl|boy)s?|lolis?|lolicon|shota\\w*"
## A description with one of these isn't about a thing.
const NOT_THINGS := "born|actor|actress|singer|musician|politician|footballer|player|athlete|writer|author|poet|king|queen|emperor|film|movie|album|song|single|band|series|episode|novel|manga|anime|character|video game|company|brand|corporation|website|software|village|town|city|municipality|district|province|county|commune|country|railway station|school|university|surname|given name|list|topics|index|disambiguation|language|dialect|people|tribe|ethnic|law|act|treaty|season|tournament|championship|club|team|award|newspaper|magazine|journal|organi[sz]ation|party|church in|parish|constituency|protein|gene|enzyme|chemical compound|medication"

static var _stop: RegEx
static var _not_things: RegEx
static var _bare: RegEx
static var _in_art: RegEx
static var _young: RegEx
static var _notice: RegEx


static func _ready() -> void:
	if _stop == null:
		_stop = RegEx.create_from_string("(?i)\\b(?:%s)" % STOP)
		_bare = RegEx.create_from_string("(?i)\\b(?:%s)\\b" % BARE)
		_in_art = RegEx.create_from_string("(?i)\\b(?:%s)\\b" % IN_ART)
		_young = RegEx.create_from_string("(?i)\\b(?:%s)\\b" % YOUNG)
		_not_things = RegEx.create_from_string("(?i)\\b(?:%s)\\b|\\(?\\d{4}\\s*[–-]\\s*\\d{4}" % NOT_THINGS)


## For a sentence the cat may read out or show.
static func kind_words(text: String) -> bool:
	_ready()
	if _stop.search(text) != null:
		return false
	return _bare.search(text) == null or (_in_art.search(text) != null and _young.search(text) == null)


## Somebody without clothes, in a painting or in stone.
static func is_bare(text: String) -> bool:
	_ready()
	return _bare.search(text) != null


static func never(text: String) -> bool:
	_ready()
	return _young.search(text) != null and (_stop.search(text) != null or _bare.search(text) != null) or RegEx.create_from_string("(?i)pa?edophil|child ?porn|\\blolis?\\b|lolicon|shotacon").search(text) != null


## For a whole page the cat has never heard of. Pages it already knows by name were looked over before.
static func lets_in(title: String, description: String, text: String) -> bool:
	_ready()
	if description == "" or title.length() > 40 or _not_things.search(description) or not kind_words(title + ". " + description):
		return false
	# A dark word somewhere in a long text is normal (octopuses have blue blood), and such sentences aren't used.
	# In the first sentence, or again and again, it's what the page is about.
	return kind_words(first_sentence(opening(title, text))) and _stop.search_all(text).size() <= maxf(text.length() / 400.0, 1.0)


## The text from where the page really begins: the first proper sentence that says what this is, not a caption or a table.
static func opening(title: String, text: String) -> String:
	var word := title.to_lower().get_slice(" ", 0)
	word = RegEx.create_from_string("[^a-z]").sub(word.left(maxi(word.length() - 2, 3)), "", true)
	# "Tulips are ...", "A candle is ..." first; then anything that at least says what it is.
	var says := RegEx.create_from_string("(?i)^(?:an? |the |in [\\w ]+, )?%s[^.]{0,80}?\\b(?:is|are|was|were|refers)\\b" % word)
	for line in text.split("\n", false):
		if line.length() > 60 and says.search(plain(line)):
			return text.substr(text.find(line))
	for line in text.split("\n", false):
		if line.length() > 60 and line.left(120).to_lower().contains(word) and RegEx.create_from_string("(?i)\\b(?:is|are|was|were|refers)\\b").search(line.left(200)):
			return text.substr(text.find(line))
	return text


static func first_sentence(text: String) -> String:
	return text.left(clampi(text.find(". ", 40), 40, 400))


## What a site says about its own pages, not what the page is about.
static func is_notice(words: String) -> bool:
	if _notice == null:
		_notice = RegEx.create_from_string("(?i)\\b(?:this (?:article|section|page) (?:needs|has|is about|relies|may|includes|contains|does|is written|possibly)|please help|help improve|unsourced material|reliable sources?|citations?|template message|talk page|remove (?:this|these) message|machine translation|find sources|from wikipedia|redirects? here|disambiguation|may refer to|cookies?|privacy policy|terms of (?:use|service)|sign up|subscribe|newsletter|all rights reserved)\\b")
	return _notice.search(words) != null


## Text as this world can show it: plain letters, nothing in brackets, no strange signs.
static func plain(text: String) -> String:
	const FROM := "áàâäãåāăąçćčďđèéêëēėęěğíìîïīįıłľñńňóòôöõøōőřśšşșťţțúùûüūůűųýÿžźżÁÀÂÄÅÇČÉÈÊËÍÎÓÔÖØŠÚÜÝŽ“”‘’–—−×…·ʻ\u00a0\u2009\u202f\u200b"
	const TO := "aaaaaaaaacccddeeeeeeeegiiiiiiillnnnoooooooorsssstttuuuuuuuuyyzzzAAAAACCEEEEIIOOOOSUUYZ\"\"''---x.-'    "
	var out := ""
	var depth := 0
	for letter in text:
		if letter in "([{":
			depth += 1
			continue
		if letter in ")]}":
			depth = maxi(depth - 1, 0)
			continue
		if depth > 0:
			continue
		var at := FROM.find(letter)
		if at >= 0:
			letter = TO[at] if at < TO.length() else ""
		match letter:
			"&": letter = "and"
			";": letter = ","
			"\n", "\t": letter = " "
			"/": letter = " or "
			"%": letter = " percent"
			"\"": letter = ""
		if letter.length() == 1 and (letter.unicode_at(0) > 126 or letter.unicode_at(0) < 32):
			continue
		out += letter
	while out.contains("  "):
		out = out.replace("  ", " ")
	return out.replace(" ,", ",").replace(" .", ".").replace(",,", ",").strip_edges()


## Not longer than this, and never in the middle of a word.
static func cut(text: String, longest: int) -> String:
	if text.length() <= longest:
		return text.strip_edges()
	var end := text.left(longest + 1).rfind(" ")
	text = text.left(end if end > longest / 3 else longest).strip_edges()
	while text.contains(" ") and text.get_slice(" ", text.get_slice_count(" ") - 1).to_lower() in ["of", "the", "a", "an", "and", "in", "on", "with", "for", "to", "at", "from", "by", "&", "-"]: # not "the lighthouse of"
		text = text.left(text.rfind(" ")).strip_edges()
	return text.rstrip(",;:-. ")
