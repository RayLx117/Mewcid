class_name Gist
extends RefCounted
## What somebody means by the words that are in it, however the sentence is built. "Catch you later" is no pattern anybody
## wrote down, but "later" and "you" in three words is a goodbye. Only asked when no plain pattern fits.

const SAD := "\\b(?:died|dying|passed away|funeral|broke up|breakup|divorce\\w*|fight with|fought with|argument|empty|numb|hopeless|worthless|useless|crying|cried|cry|lonely|failed|flunked|fired|laid off|sick|hospital|hurts?|pain|scared|afraid|anxious|worried|stressed|overwhelmed|ignored|bullied|upset|unhappy|sad|miserable|awful|terrible|horrible|heartbroken|depressed|embarrassed|ashamed|disappointed|frustrated|struggling|burnt? out|not okay|nobody (?:likes|cares|gets)|no one (?:likes|cares|gets)|give up|gave up|what a day|some company|worst|sucks|suck|ruined|feeling (?:a bit |a little |kind of |so |really )?(?:off|down|low|blue|weird)|rough|tough)\\b"
const GLAD := "\\b(?:happy|glad|excited|yay+|woo+ ?hoo+|hooray|aced|won(?!')|passed|finally|proud|promoted|promotion|hired|graduated|amazing|awesome|great|wonderful|fantastic|perfect|best|fun|lucky|relieved|good news|stoked|thrilled)\\b"
const NICE := "\\b(?:sweet|cute|cutest|adorable|adore|love|lovely|kind|precious|beautiful|gorgeous|pretty|amazing|awesome|incredible|wonderful|great|perfect|genius|talented|clever|smart|impressive|impressed|aw+|cutie|sweetheart|sweetie|cheer me up|makes? my day|cozy|magical|stunning|favou?rite|best|fun|cool|neat|good)\\b"
const UNKIND := "\\b(?:creep|creepy|annoying|annoy|gross|hate|ugly|dumb|stupid|useless|worst|idiot|lame|ruin(?:ed)?|broke it|messed up|disgusting|pathetic|loser|terrible|awful)\\b"
const NOT := "\\b(?:not|isn't|aren't|wasn't|don't|doesn't|didn't|never|no|hardly|can't|won't)\\b"
## Of few words, one is enough.
const SHORT := {
	"bye": "\\b(?:later|bye+|farewell|gotta|nighty|toodles|ciao|adios|so long|take care|peace out|signing off|log(?:ging)? off)\\b",
	"thanks": "\\b(?:cheers|grateful|thankful|appreciated?|thanks|bless you)\\b",
	"sorry": "\\b(?:who+ps|oops|oopsie|apolog\\w+|sorry|regret|by accident|accidentally)\\b",
	"quiet": "^(?:s+h+|hush|quiet|silence|zip it|not now)\\b",
	"come": "\\b(?:over here|here (?:kitty|boy|girl|buddy)|p(?:sp)+s*|get over here)\\b",
	"tired": "\\b(?:yawn\\w*|zzz*|need (?:a nap|sleep|coffee))\\b",
	"hello": "\\b(?:hello|hi|hey|greetings|howdy|hola|ahoy|good (?:morning|evening|afternoon|day))\\b",
}
## That is no matter for a game to be clever about.
const IN_NEED := "\\b(?:kill(?:ing)? myself|end (?:my|it) (?:life|all)|want to die|wish i (?:was|were) dead|suicid\\w*|hurt(?:ing)? myself|cut(?:ting)? myself|self.?harm|don'?t want to (?:live|be alive|be here anymore)|no reason to live)\\b"


static func _is(pattern: String, said: String) -> bool:
	return YourWords._has(pattern, said) != null


## A question, even if the mark is missing.
static func asks(said: String) -> bool:
	return _is("^(?:(?:hey|so|ok|okay|and|but|well|wait|hm+|um+|yo)[, ]+)*(?:who|whose|what(?!'?s? (?:a|an) )|where|when|why|how(?! (?:cool|nice|sweet|cute|lovely|pretty|funny|sad|awful|beautiful|great|awesome|adorable|weird)\\b)|which|is|are|was|were|do|does|did|can|could|will|would|should|have|has|am)\\b", said)


static func is_a_feeling(word: String) -> bool:
	return _is("^(?:" + SAD.trim_prefix("\\b").trim_suffix("\\b") + "|" + GLAD.trim_prefix("\\b").trim_suffix("\\b") + "|" + NICE.trim_prefix("\\b").trim_suffix("\\b") + ")$", word)


static func in_need(said: String) -> bool:
	return _is(IN_NEED, said)


## You, and it isn't well with you. Asked before anything else in the sentence counts: "my dog died" isn't about dogs.
static func is_sad(said: String) -> bool:
	if not _is(SAD, said) or _is("\\byou(?:r|'re)?\\b", said) or said.ends_with("?"):
		return false
	if _is("^(?!i\\b|we\\b|life|(?:that|the|this|my) (?:day|week|night)|today|everything|this day|it\\b|this$|this sucks|that sucks|school|work|my)(?:that |the |this |those |these )?[a-z]+(?: [a-z]+)? (?:really |just |totally )?(?:sucks?|is the worst|are the worst|(?:is|are|was|were) (?:so |really |just )?(?:awful|terrible|horrible|sad))\\b", said): # "poetry sucks" is about poetry
		return false
	return (_is("\\b(?:i|i'm|i've|my|me|we|our)\\b", said) or said.split(" ", false).size() <= 4) and not _is(NOT + "(?: \\w+)? " + SAD, said)


## The kind it is, as Talking.MEANT has them, or "".
static func of(said: String) -> String:
	var many := said.split(" ", false).size()
	if many <= 6:
		for kind: String in SHORT:
			if _is(SHORT[kind], said):
				return kind
	var no := _is(NOT, said)
	var you := _is("\\b(?:you|your|you're)\\b", said)
	var me := _is("\\b(?:i|i'm|i've|my|we|our)\\b", said)
	if said.ends_with("?") or asks(said):
		return ""
	if no and _is("\\b(?:fan of|into|feeling|liking) (?:it|this|that|these|those)\\b", said):
		return "dislike"
	if _is(UNKIND, said) and not no:
		return "mean" if you else "dislike"
	if no and _is(NICE, said) and many <= 7:
		return "dislike" if not you else ""
	if no:
		return ""
	if _is(GLAD, said) and me and not you:
		return "glad"
	if _is(NICE, said) and (you or many <= 6):
		return "sweet"
	return "glad" if _is(GLAD, said) else ""
