class_name Gate
extends RefCounted
## Decides what from the internet may come in. It works the safe way round: nothing passes unless it
## is clearly a kind of thing the cat can picture, and even then not if any of these words are about.
## Text that passes is only ever read and shown, never run.

## Beginnings of words, so "kill" also stops "killed" and "killer".
const STOP := "war|wars|warfare|warship|battle|weapon|gun|guns|gunfire|rifle|pistol|bomb|missile|grenade|ammunition|kill|murder|massacre|genocid|execut(?:ed|ion)|assassin|death|dead|deadl|died|dies|dying|suicid|corpse|cadaver|funer|grave(?:yard|s)?\\b|coffin|blood(?!hound|root)|gore|tortur|abus|rape|rapist|sex|erotic|porn|genital|penis|vagina|breast|nude|naked|copulat|mating|sperm|semen|prostitut|drug|narcotic|cocaine|heroin|opium|cannabis|marijuana|tobacco|cigar|smoking|alcohol|liquor|beer|wine|whisk|vodka|drunk|poison|venom|toxic|lethal|fatal|disease|cancer|tumou?r|infect|virus|bacteri|parasit|plague|epidemic|pandemic|syndrome|disorder|nazi|hitler|fascis|racis|racial|slave|slavery|coloni[sz]|terror|extremis|religio|christ|jesus|allah|islam|muslim|jew|jewish|hindu|god|gods|satan|devil|demon|politic|president|dictator|election|abort|crime|criminal|prison|gambl|casino|betting|circumcis|castrat|slaughter|butcher|cull|extinct|endangered|pest|vermin|faec|feces|urine|excrement|lawsuit|controvers|scandal|crash|disaster|victim|injur"
## A description with one of these isn't about a thing.
const NOT_THINGS := "born|actor|actress|singer|musician|politician|footballer|player|athlete|writer|author|poet|king|queen|emperor|film|movie|album|song|single|band|series|episode|novel|manga|anime|character|video game|company|brand|corporation|website|software|village|town|city|municipality|district|province|county|commune|country|railway station|school|university|surname|given name|list|topics|index|disambiguation|language|dialect|people|tribe|ethnic|law|act|treaty|season|tournament|championship|club|team|award|newspaper|magazine|journal|organi[sz]ation|party|church in|parish|constituency|protein|gene|enzyme|chemical compound|medication"

static var _stop: RegEx
static var _not_things: RegEx


static func _ready() -> void:
	if _stop == null:
		_stop = RegEx.create_from_string("(?i)\\b(?:%s)" % STOP)
		_not_things = RegEx.create_from_string("(?i)\\b(?:%s)\\b|\\(?\\d{4}\\s*[–-]\\s*\\d{4}" % NOT_THINGS)


## For a sentence the cat may read out or show.
static func kind_words(text: String) -> bool:
	_ready()
	return _stop.search(text) == null


## For a whole page the cat has never heard of. Pages it already knows by name were looked over before.
static func lets_in(title: String, description: String, text: String) -> bool:
	_ready()
	if description == "" or title.length() > 40 or _not_things.search(description) or not kind_words(title + ". " + description):
		return false
	# One unlucky word in a long text can happen; more than that is what it's about.
	return _stop.search_all(text.left(1500)).size() <= 1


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
	return text.left(end if end > longest / 3 else longest).strip_edges()
