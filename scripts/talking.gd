class_name Talking
extends RefCounted
## You say something, and it means that you're here and want something from it. It works out what you want, answers in its
## own way, and does it. A sentence can hold several things. If it can't tell what you mean, it asks.
##
##   exchange.gd     what belongs together in a conversation
##   deeds.gd        what can come of your words: everything it could do right now, your orders and its plans
##   showing.gd      what you hold out to it
##   your_words.gd   what stays with it
##
## Who finds the words: the big mind you linked (far_mind.gd) for what is hard, the small model on this computer (brain.gd)
## for the rest, and its instinct if there is neither. What really happens goes through deeds.gd in all three cases.

const BUILDINGS := Mega.ORDERS + "|" + Movers.ORDERS + "|" + Machine.ORDERS + "|house|room|building|home|hall|castle|temple|church|cathedral|palace|tower|hut|cabin|shed|library|museum|workshop|studio|pavilion|greenhouse|barn|villa|mansion|cottage|shop|cafe|gallery|fort|fortress|pagoda|chapel|mosque|igloo|observatory|theater|theatre|school|factory|courtyard|treehouse|skyscraper|bungalow|monastery|station|garden|park|orchard|maze|labyrinth|plaza|town square|restaurant|bakery|arcade|stadium|hotel|zoo|hospital|aquarium|cinema|movie theater|police station|fire station|supermarket|planetarium|bathhouse|tavern|clubhouse|bookstore|laboratory|farm|post office|meadow|pond|fountain|statue|sculpture|monument|colossus|memorial|obelisk|totem pole|column|arch"
const LOOKS := "big|bigger|huge|giant|small|smaller|little|tiny|tall|taller|high|higher|low|lower|shorter|wide|wider|narrow|narrower|long|longer|round|rounder|darker|brighter|old|ancient|new|modern|fancy|cozy|cosy|beautiful|pretty|cool|nice|crazy|weird|round|square|brick|stone|wood|wooden|timber|glass|marble|concrete|steel|metal|clay|mud|bamboo|gothic|roman|greek|japanese|chinese|medieval|baroque|open|dark|light|bright|colorful|two|three|story|storey|floors?|really|very|super"
const DEEDS := ["nothing", "come", "follow", "leave", "play", "sleep", "look", "make", "draw", "act", "look up"] # what the small model may choose
const TONES := ["plain", "happy", "sad", "angry", "scared", "surprise", "idea", "sleepy"]
## What people say, and what is meant by it. The first that fits counts. (…) is what it's about.
const MEANT := [
	["time", "\\bwhat time is it\\b|\\bwhat(?:'?s| is) the time\\b|\\bis it (?:late|early|night|day|morning|already (?:late|night|morning))\\b|\\bwhat day is (?:it|today)\\b"],
	["nevermind", "^(?:oh |ok |okay |well |ah )*(?:never ?mind(?: that| it| about (?:it|that))?|forget (?:it|about it|that)|nvm|(?:it )?doesn'?t matter|it'?s nothing)$"],
	["guess", "^(?:hey |ok |okay |so )*guess what$|^you know what$|\\byou(?:'ll| will) never guess\\b"],
	["surprise", "^(?:please )?surprise me\\b|\\b(?:make|build|draw|create|paint) (?:me |us )?(?:something|anything|whatever|what you (?:want|like))\\b(?! (?:like|about|with|for|to|that))"],
	["learned", "\\bwhat(?:'s| is| was) the (?:coolest|best|weirdest|strangest|craziest|funniest|most [a-z]+|last|newest|biggest) thing (?:that )?you(?:'ve| have)? (?:ever |just )?(?:found|find|saw|seen|read|learned|looked up)\\b|\\bwhat (?:did|have|'?ve) you (?:just |recently )?(?:learn(?:ed|t)?|read|see|seen|find|found|discover(?:ed)?)\\b|\\bdid you (?:find|learn|read|see|discover) (?:out )?(?:something|anything)\\b|\\btell me something\\b|\\b(?:anything|something) (?:new|interesting)\\b"],
	["computer", "\\b(?:get|move|come|step) (?:off|away from) (?:of )?(?:the|that|your) (?:computer|screens?|keyboard)\\b|\\bmy turn\\b.{0,12}\\b(?:computer|screens?|browser)\\b|\\b(?:let me|can i|may i|could i|i want to|i need to) (?:please )?(?:use|have|get on|go on|try) the (?:computer|browser)\\b|\\bi need the (?:computer|browser)\\b"],
	["funny", "\\b(?:hilarious|lmao|lmfao|rofl)\\b|^(?:lol|(?:ha){2,}|hehe\\w*|hihi\\w*)\\b|\\b(?:that|this|it|you)(?:'?s| is| was| are|'re) (?:so |really |very |too |pretty )*funny\\b|\\byou (?:made|make) me laugh\\b"],
	["quiet", "\\b(?:be|stay|keep) (?:quiet|silent)\\b|\\bhush\\b|\\b(?:stop|quit) talking\\b|\\bnot so loud\\b"],
	["sorry", "^my b$|\\b(?:i'?m |i am )?(?:so )?sorry\\b|didn'?t mean to|forgive me|^(?:oops|my bad|my fault|apologies)\\b|\\b(?:my apologies|i apologi[sz]e|that was my (?:bad|fault))\\b"],
	["no", "^no,? thank(?:s| you)\\b|^(?:nah|nope),? (?:thanks|i'?m good)\\b"],
	["thanks", "\\bthank(?:s| you)\\b|\\b(?:much )?appreciate (?:it|that|you|this)\\b|\\bmuch appreciated\\b"],
	["mean", "\\bi hate you\\b|\\b(?:bad|stupid|dumb|ugly) (?:cat|kitty|kitten|raccoon|animal|thing|boy|girl)\\b|\\byou(?:'?re| are) (?:so )?(?:bad|stupid|dumb|ugly|annoying|weird)\\b|\\b(?:screw|fuck) (?:you|off)\\b|\\byou suck\\b|(?<!won't )(?<!not )(?<!never )(?<!doesn't )(?<!can't )(?<!to )\\bshut up\\b"],
	["leave", "\\bgo away\\b|\\bleave me\\b|\\bshoo\\b"],
	["sweet", "\\bi (?:really )?(?:love|like) you\\b|\\b(?:good|great|nice|amazing|awesome|excellent|fantastic|lovely) (?:cat|kitty|kitten|raccoon|boy|girl|job|work)\\b|\\byou did (?:so |really |very )?(?:well|good|great|amazing)\\b|\\b(?:that|this|it|these|they)(?<!they)(?<!these)(?:'?s| is| are|'?re| looks?| turned out) (?:so |really |very |just |absolutely |pretty )*(?:amazing|incredible|beautiful|gorgeous|awesome|wonderful|lovely|fantastic|great|cute|adorable|perfect|impressive|stunning|cool|nice)\\b|\\bi(?:'m| am) (?:so )?proud of you\\b|\\byou(?:'?re| are) (?:so )?(?:cute|sweet|good|great|smart|funny|pretty|adorable|the best)\\b|\\bwell done\\b|\\byou(?:'?re| are) (?:my|the) (?:very )?(?:best|favou?rite|sweetest|cutest)\\b|\\bi (?:really |fully )?trust you\\b|\\byou (?:mean|make) (?:so much|a lot|the world|me (?:so |really )?(?:happy|smile))\\b|\\bi(?:'m| am) (?:so )?(?:glad|happy|lucky) (?:to have|i have|that i have) you\\b"],
	["dislike", "\\bi (?:really )?(?:don'?t|do not) (?:really )?(?:like|love) (?:it|that|this|these|those|them)\\b|\\b(?:that|this|it)(?:'?s| is| looks) (?:so |really |very |kinda |kind of |a bit |a little |pretty )*(?:ugly|bad|boring|gross|terrible|awful|disgusting)\\b"],
	["wake", "\\bwake up\\b"],
	["pet", "\\b(?:can|may|could|let) (?:i|me) (?:pet|touch|hug|hold|cuddle|scratch) you\\b|\\b(?:want|need) (?:a )?(?:hug|cuddles?|pets?|scratch\\w*)\\b|\\bgive (?:you|me) a hug\\b"],
	["bye", "^(?:(?:ok|okay|alright|well|anyway),? )*(?:bye|goodbye|see (?:you|ya)|cya|i(?:'m| am) (?:leaving|off|heading (?:out|off|home)|going (?:out|now|home|to (?:bed|sleep|work|school)))|(?:i(?:'ll| will) )?be (?:right )?back|(?:i(?:'ll| will) )?see you|have a (?:good|nice) (?:one|day|night)|i (?:have to|gotta|need to) go|gotta go|talk (?:to you )?later)\\b"],
	["miss", "\\bi (?:really )?miss(?:ed)? you\\b|\\b(?:did|do) you (?:ever )?miss me\\b|\\bi(?:'m| am) (?:back|home)\\b|\\blong time no see\\b|\\bit(?:'?s| has) been (?:a while|so long|ages|forever)\\b"],
	["down", "\\bi(?:'m| am| feel|'m feeling| am feeling)(?: so| really| very| a bit| kind of| pretty)? (?:sad|down|lonely|upset|not (?:ok|okay|good|well|happy)|scared|afraid|stressed|anxious|crying|hurt|alone|awful|terrible|horrible|bad|miserable|sick|depressed|heartbroken|worried|nervous)\\b|^(?:i'?m )?(?:not|isn'?t|i'?m not) (?:really |doing |feeling |so |very |too )*(?:great|good|well|okay|ok|alright)$|\\b(?:not|isn'?t) (?:doing|feeling) (?:so |very |too |that )?(?:great|good|well|okay)\\b|\\b(?:bad|rough|hard|terrible|awful|long) day\\b|\\b(?:day|week|work|school|today) (?:was|is|has been|went) (?:so |really |very |pretty |kind of |a bit )*(?:bad|rough|hard|terrible|awful|badly|tough|stressful|the worst)\\b|\\bi (?:lost|failed|miss) my\\b"],
	["tired", "\\bi(?:'m| am| feel)(?: so| really| very| a bit| pretty)? (?:tired|sleepy|exhausted|worn out|beat|drained)\\b|^(?:so |very |really |pretty |kinda )*(?:tired|sleepy|exhausted)\\b|\\bi (?:can'?t|couldn'?t|didn'?t|barely) (?:really )?(?:sleep|slept)\\b|\\b(?:day|week|work|school|today) (?:was|is|has been) (?:so |really |very |pretty )*(?:exhausting|tiring|long)\\b"],
	["bored", "\\bi(?:'m| am)(?: so| really| a bit)? bored\\b|\\b(?:what (?:should|can|could) (?:we|i) do|let'?s do something)\\b"],
	["glad", "\\bi(?:'m| am| feel)(?: so| really| very)? (?:happy|glad|excited|great|good)\\b|\\b(?:good|great|best) day\\b|\\bi (?:got|have) (?:a |the |my )?(?:new job|good news|great news|promotion)\\b|\\bi (?:did it|won|passed|made it)\\b|\\b(?:day|week|work|school|today|weekend) (?:was|is|has been|went) (?:so |really |very |pretty |actually )*(?:good|great|awesome|amazing|nice|fun|well|lovely|wonderful|fantastic)\\b"],
	["plans", "\\b(?:what(?:'?s| is| are)|tell me|show me) (?:you |your |the )?(?:next )?plans?\\b|\\bwhat(?:'?s| is) next\\b|\\bwhat (?:are you going to|will you|do you want to|do you wanna) (?:do|make|build|draw)\\b|\\bon your list\\b|\\b(?:got|have|any) (?:any |some )?plans\\b"],
	["made", "\\bwhat (?:have|did|'?ve) you (?:already |ever )?(?:make|made|build|built|draw|drawn|done|do|been (?:up to|making|building|doing))\\b(?! (?:like|think|know))|\\bwhat(?:'d| did) (?:you|i) (?:do|get up to|miss)\\b"],
	["can", "\\bwhat (?:can|could) you do\\b|\\bwhat are you able\\b"],
	["other", "\\b(?:where|how|what|who|is)(?:'?s| is| about| does)? (?:the |your )?(?:other one|friend|raccoon|cat)\\b(?! (?:house|home|room))|\\bdo you (?:like|love|get along with) (?:the |your )(?:raccoon|cat|friend)\\b"],
	["me", "\\bdo you (?:remember|know|like|love) me\\b|\\bwhat do you (?:know|remember|think) (?:about|of) me\\b|\\bwhat do i like\\b"],
	["come", "\\bcome (?:here|over|closer|with me|on)\\b|\\bfollow me\\b|^(?:please |hey )*come (?:and )?(?:sit|see|look|play|stand|walk|join)\\b|\\b(?:want to|let'?s) go (?:outside|out|somewhere|for)\\b|\\b(?:want to|wanna|let'?s|shall we|can we) (?:hang out|hang|sit together|go for a walk|take a walk|walk (?:around|together)|explore|cuddle)\\b"],
	["sleep", "\\bgo to (?:sleep|bed)\\b|\\bgood ?night\\b|\\bsleep (?:well|tight)\\b|\\bsweet dreams\\b|^(?:you should |go |please |maybe |why don'?t you |get some )*(?:(?:take|have) a (?:break|nap|rest)|rest|relax|sleep)(?: (?:now|a bit|a little|please|for a bit))?$"],
	["play", "\\b(?:wanna|want to|let'?s|shall we|can we|will you) play\\b|\\bplay with me\\b|\\b(?:want to|let'?s|shall we|can we) (?:race|play|dance|jump around|have fun)\\b|\\bhide and seek\\b|\\bcatch me\\b|\\btag,? you'?re it\\b"],
	["doing", "\\bwhat (?:are you|r u|you) (?:doing|making|building|drawing|up to|thinking|looking at|reading|watching)\\b|\\bwhere (?:are|r) you (?:going|headed|off to)\\b|\\bwhat have you been (?:up to|doing)\\b|\\bwhatcha\\b|\\bwhat(?:'?s| is) on your mind\\b|\\bare you busy\\b"],
	["build", "\\b(?:build|make|design|construct|create|put(?: up)?|add|i want|i need|i'?d like|can i have) (?:me |us )?(?:an? |the |some |another |my |our )?([a-z0-9,' -]{0,60}?)\\b(" + BUILDINGS + ")s?\\b(.*)$"],
	["make", "\\b(?:make|build|draw|sculpt|paint|create|making|(?<!your )(?<!the )(?<!this )(?<!that )(?<!my )(?<!best )(?<!a )(?<!cool )(?<!nice )(?<!whole )(?<!big )building|sculpting|craft|(?<=you )do|carve|knit|bake|design|(?:(?<=please )|(?<=you )|(?<=and )|(?<=^))(?:put(?: down| up)?|place|add)) (?:me |us )?(?:an? |the |some |another )?([a-z][a-z' -]{1,30})(?![a-z'])"],
	["look up", "\\b(?:look up|search(?: for)?|google|find out(?: more)? about|read (?:up )?(?:about|on)|look for|learn (?:more )?about|research|look into|find out (?:how|what|why|where)|figure out (?:how|what|why)|show me what) (?:an? |the |some )?([a-z][a-z' -]{1,30})(?![a-z'])"],
	["how", "\\bhow(?:'?s it going| are you| do you feel(?! about)| was your day)\\b|\\b(?:are you|why are you|you (?:look|seem|sound)) (?:so |really |a bit |feeling )*(?:ok|okay|alright|happy|sad|tired|angry|mad|scared|hungry|bored|quiet|lonely|excited|grumpy|upset)\\b|\\b(?:are you|you) having (?:a good |a nice |any )?(?:fun|day|time)\\b|\\bdid you (?:sleep|dream)\\b|\\bhow did you sleep\\b|\\btell me about your (?:day|night|morning)\\b|\\byou (?:okay|ok|alright|all right|good)\\b.{0,12}\\?|\\bhow(?:'?s| is) my .{0,16}(?:cat|kitty|raccoon|friend|buddy)\\b|^you (?:hungry|tired|sleepy|ok|okay|alright|good|cold|bored)\\?$|\\bwhat'?s wrong\\b|\\bsup\\b|\\bwhat'?s up\\b"],
	["who", "\\bwho are you\\b|\\bwhat are you(?: exactly| even)?$|\\bwhat are you\\?|\\bwhat(?:'?s| is) your name\\b"],
	["love", "\\bwhat do you (?:like|love|enjoy)\\b|\\bwhat are you (?:into|obsessed with|interested in)\\b|\\bwhat(?:'?s| is) your favou?rite\\b"],
	["like", "\\b(?:do you (?:like|love|know|remember)(?: what)?|have you (?:ever )?(?:seen|heard of|tried|been to|met|read about)|did you (?:ever )?(?:see|hear of|try)|what do you (?:know|think) (?:about|of)|how do you feel about|what about|are you (?:into|a fan of)) (?:an? |the |some |about |any )?([a-z][a-z' -]{1,30})(?![a-z'])"],
	["i like", "\\b(?:i (?:really )?(?:like|love|enjoy|adore|collect|play|study)|i(?:'ve| have) been (?:learning|playing|practicing|studying|into)|i(?:'m| am) (?:really |so |very |totally )*(?:into|obsessed with|a (?:big |huge )?fan of|interested in|learning)|my (?:favou?rite|hobby|passion)(?: [a-z]+)? is) (?:an? |the |some |to )?([a-z][a-z' -]{1,30})(?![a-z'])"],
	["wonders", "\\bdifference between (?:an? |the )?([a-z]+)"],
	["what is", "\\bwhat(?:'?s| is| are) (?:an? |the )?([a-z][a-z' -]{1,30})|\\btell me about (?:an? |the |your )?([a-z][a-z' -]{1,30})|\\bexplain (?:to me )?(?:what )?(?:an? |the )?([a-z][a-z' -]{1,30}?)(?: is| are| means)?(?: to me)?$|\\b(?:any idea|do you know|know|wonder|wondering) what (?:an? |the )?([a-z][a-z' -]{1,30}?) (?:is|are|was|were)\\b"],
	["wonders", "^(?:can|do|does|did|are|is) (?:an? |the )?(?!you\\b|your\\b|i\\b|my\\b|we\\b|it\\b|he\\b|she\\b|they\\b|that\\b|this\\b|there\\b)([a-z]+) (?:[a-z' ]{2,30})\\?*$|^(?:hey |so |and |but |ok |hm+ |i wonder |do you know |any idea )*(?:why|how|where|when|who|which|what)(?: (?:kind|sort|type|many|much|big|old|far|fast|tall|long|deep|high|heavy))? (?:do|does|did|is|are|was|were|can|could|would|has|have|invented|made|discovered|built|lives?|[a-z]+s)\\b (?:an? |the |some )?(?!you\\b|your\\b|i\\b|my\\b|we\\b|it\\b|he\\b|she\\b|they\\b|that\\b|this\\b)([a-z][a-z' -]{1,40})(?![a-z'])"],
	["hello", "^(?:hi|hey|hello|hiya|yo|g'day|heya|howdy|good morning|good evening|morning|meow|mew)\\b"],
	["yes", "^(?:yes|yeah|yep|yup|sure|ok|okay|of course)\\b"],
	["no", "^(?:no(?! one\\b)|nope|nah|not now)\\b"],
]
const WISHES := [
	"\\b(?:i|we)(?:'ve| have)? (?:really |just |also |kind of |kinda |do |still )*(?:want|need|wish for|wish (?:i|we) had|could use|would (?:really )?(?:like|love|want)|'d (?:really )?(?:like|love|want)|always wanted|should (?:totally |really |definitely |maybe )?(?:have|get)|have to have|must have|gotta have) (?:you to (?:make|build) (?:me |us )?)?(?:an?|some|another|more|one of those|two|three) ([a-z][a-z' -]{1,40})(?![a-z'])",
	"\\b(?:i'd|we'd) (?:really )?(?:like|love|want) (?:to (?:have|see|get) )?(?:an?|some|another|more) ([a-z][a-z' -]{1,40})(?![a-z'])",
	"\\b(?:can|could|may) (?:i|we) (?:please )?(?:have|get) (?:an?|some|another|something like an?) ([a-z][a-z' -]{1,40})(?![a-z'])",
	"\\b(?:give|get|bring) (?:me|us) (?:an?|some|another) ([a-z][a-z' -]{1,40})(?![a-z'])",
	"^(?:please )?(?:an?|another|one more) ([a-z][a-z' -]{1,40}?),? please$",
	"\\b(?:how|what) (?:about|if (?:we|you|i|there) (?:had|have|made|make|built|build|got|get|was|were)) (?:an?|some|another) ([a-z][a-z' -]{1,40})(?![a-z'])",
	"\\b(?:it|that) (?:would|'d) be (?:so |really |very )?(?:cool|nice|great|fun|awesome|cute|neat|lovely|amazing|good) (?:to have|if (?:we|i|there) (?:had|was|were)|with) (?:an?|some|another) ([a-z][a-z' -]{1,40})(?![a-z'])",
	"^(?:maybe |oh |ooh |hey |and |i think |i bet |you know what |honestly )*(?:an?|some|another) ([a-z][a-z' -]{1,40}?) (?:would|could|might) (?:be|look) (?:so |really |very )?(?:cool|nice|great|fun|awesome|cute|neat|lovely|amazing|good|perfect)",
	"\\b(?:there (?:should|could) be|(?:this|that|it|here|(?:this|that|the|your|my|our) [a-z]+) (?:really )?(?:needs|could use|is missing)|let'?s (?:have|get)) (?:an?|some|another) ([a-z][a-z' -]{1,40})(?![a-z'])",
]
## There are models of those, too, but whoever wants one wants the real thing.
const IDLE := {"cat": "i'm sitting in a thought. it's roomy.|looking around. somebody has to know where everything is.|a bit of nothing. i'm good at it. and you?|waiting for the next idea. it's late.|listening to the floor. it has a lot to say today.|nothing. it takes longer than one thinks.|i was looking at you, just now.",
	"raccoon": "planning. it looks like standing around. it's planning.|guarding this spot. very successfully.|thinking big. standing small.|nothing, and i'm busy with it. what's up?|on break. don't tell the boss. i'm the boss.|waiting for somebody to say 'build something'.|counting my blessings. and my bricks."}
const NOT_MADE := ["beat", "beats", "produce", "sort", "attitude", "worry", "sake", "couple", "sure", "sense", "reservation", "appointment", "detour", "mistakes", "choices", "progress", "excuse", "excuses", "offer", "exception", "entrance", "impression", "speech", "calls", "seventeen", "eighteen", "nineteen", "twenty", "thirty", "forty", "fifty", "hundred", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "suspense", "triple", "double", "yourself", "home", "straighter", "neat", "mild", "weird", "dirty", "backflip", "flip", "handstand", "cartwheel", "somersault", "frontflip", "headstand", "pose", "trick", "dance", "party", "wish", "phone call", "deal", "bet", "mess", "noise", "difference", "mistake", "decision", "plan", "effort", "point", "promise", "fuss", "scene", "living", "break", "hug", "nap", "pet", "favor", "favour", "minute", "second", "hand", "kiss", "look", "word", "story", "joke", "game", "friend", "name", "question", "answer", "idea", "moment", "rest", "sleep", "walk", "coffee", "money", "food", "water", "help", "love", "home", "job", "day", "holiday", "vacation", "change", "doctor", "drink", "snack", "phone", "computer", "pick", "choice", "turn", "try", "test", "win", "guess", "bet", "deal", "plan", "point", "care", "need", "want", "wait", "stop", "start", "end", "way", "lot", "bit", "side", "part", "kind", "sort", "type", "reason", "problem", "fun", "luck", "joy", "work", "trip", "visit", "talk", "chat", "call", "show", "use", "shot", "hint", "clue"]
const GOES_ON := ["ever", "now", "last", "tonight", "together", "instead", "soon", "later", "quick", "quickly", "right", "fly", "swim", "grow", "sleep", "come", "made", "move", "taste", "smell", "feel", "happen", "exist", "called", "invented", "blue", "green", "red", "big", "small", "fast", "old", "work", "works", "looks", "look", "sounds", "sound", "means", "mean", "lives", "live", "feels", "tastes", "smells", "moves", "yesterday", "again", "today", "tomorrow", "already", "too", "maybe", "eat", "eats"]
const LITTLE := ["beats", "beat", "produce", "couple", "sake", "switch", "special", "corner", "the", "and", "you", "your", "with", "that", "this", "what", "when", "where", "there", "have", "here", "just", "like", "love", "want", "about", "from", "they", "them", "then", "some", "very",
	"really", "please", "think", "know", "make", "made", "look", "will", "would", "could", "should", "does", "dont", "cant", "going", "come", "good", "nice", "cool", "thing", "things", "something", "anything", "time", "today",
	"because", "maybe", "today", "cat", "kitty", "raccoon", "little", "much", "more", "been", "were", "are", "is", "see", "say", "tell", "still", "again", "also", "how", "why", "who", "can", "not", "but", "for", "her", "his", "it's", "i'm", "it", "a", "an", "i", "me", "my", "we", "us", "do", "did", "so", "to", "in", "on", "of", "at", "be", "one", "ones", "those", "these", "another", "don't", "didn't", "can't", "what's", "that's", "he", "she", "or", "if", "no", "yes"]
const SHORT := {"g2g": "got to go", "gtg": "gotta go", "wth": "what the hell", "smh": "shaking my head", "wyd": "what are you doing", "hbu": "how about you", "wbu": "what about you", "istg": "i swear", "ikr": "i know right", "imo": "i think", "fyi": "by the way", "asap": "as soon as possible", "tmrw": "tomorrow", "tmr": "tomorrow", "bday": "birthday", "bf": "boyfriend", "gf": "girlfriend", "bff": "best friend", "ppl": "people", "smth": "something", "sth": "something", "nth": "nothing", "abt": "about", "b4": "before", "2day": "today", "gr8": "great", "l8r": "later", "thru": "through", "prob": "probably", "prolly": "probably", "def": "definitely", "obv": "obviously", "rly": "really", "srsly": "seriously", "jus": "just", "wat": "what", "wut": "what", "dat": "that", "da": "the", "dis": "this", "wanna": "want to", "im": "i'm", "ive": "i've", "id": "i'd", "u": "you", "ur": "your", "r": "are", "ya": "you", "pls": "please", "plz": "please", "ty": "thanks", "thx": "thanks", "tysm": "thanks", "thank u": "thanks", "brb": "be right back", "ttyl": "talk to you later", "idk": "i don't know", "dont": "don't", "cant": "can't", "didnt": "didn't", "whats": "what's", "thats": "that's", "youre": "you're", "lets": "let's", "wheres": "where's", "hows": "how's", "gimme": "give me", "lemme": "let me", "cuz": "because", "bc": "because", "rn": "right now", "omg": "wow", "youd": "you'd", "youll": "you'll", "youve": "you've", "theyd": "they'd", "theyll": "they'll", "theyre": "they're", "theyve": "they've", "hed": "he'd", "hes": "he's", "shes": "she's", "whos": "who's", "theres": "there's", "itll": "it'll", "itd": "it'd", "weve": "we've", "wont": "won't", "doesnt": "doesn't", "isnt": "isn't", "arent": "aren't", "wasnt": "wasn't", "werent": "weren't", "couldnt": "couldn't", "shouldnt": "shouldn't", "wouldnt": "wouldn't", "havent": "haven't", "hasnt": "hasn't", "hadnt": "hadn't", "aint": "ain't", "whatd": "what did", "howd": "how did", "whered": "where did", "thatll": "that'll", "thatd": "that'd", "idc": "i don't care", "idgaf": "i don't care", "stfu": "shut up", "gtfo": "get out of here", "wdym": "what do you mean", "omw": "on my way", "afk": "be right back", "gl": "good luck", "glhf": "good luck", "gj": "good job", "ong": "for real", "irl": "in real life", "atm": "right now", "lmk": "let me know", "ofc": "of course", "obvs": "obviously", "btw": "by the way", "fml": "i can't even", "ffs": "what the hell", "jfc": "oh my god", "tf": "the hell", "af": "as hell", "sm": "so much", "yw": "you're welcome", "np": "no problem", "iirc": "i think", "afaik": "i think", "tfw": "when", "nvr": "never", "sry": "sorry", "soz": "sorry", "tho": "though", "cus": "because", "coz": "because", "sumthin": "something", "somethin": "something", "nothin": "nothing", "doin": "doing", "goin": "going", "makin": "making", "lookin": "looking", "talkin": "talking", "buildin": "building", "feelin": "feeling", "workin": "working", "tryna": "trying to", "finna": "going to", "boutta": "about to", "imma": "i'm going to", "ima": "i'm going to", "y'all": "you all", "yall": "you all", "luv": "love", "hai": "hi", "hewwo": "hello", "pwease": "please", "sowwy": "sorry", "u're": "you're", "ur'e": "you're", "cud": "could", "wud": "would", "shud": "should", "enuf": "enough", "tonite": "tonight", "nite": "night", "skool": "school", "frend": "friend", "freind": "friend"}
const TIDIES := "^(?:please |can you |could you |will you |let's |now |go )*(?:tidy|clean(?: up)?|organi[sz]e|sort|arrange|rearrange|line up|straighten(?: up)?)\\b|\\b(?:move|put|set|place) (?:all|every|my things|your things|the things|the sculptures|everything|them all|these things|those things)\\b.*|\\b(?:in a row|in rows|in order|in a line|in a circle)$"
const SIMPLE := ["nevermind", "guess", "funny", "quiet", "computer", "time", "hello", "yes", "no", "thanks", "sorry", "sweet", "leave", "come", "sleep", "play", "private", "name", "again", "really", "too", "pet", "bye", "wake"]
const PLAIN := ["make", "look up", "come", "leave", "play", "sleep"]
## Somebody tells about it, or asks about it. That is no order.
const NO_ORDER := "^(?:(?:but|and|so|hey|oh|well|do you think) )*(?:should|shall|if) (?:i|you) (?!make you|build you|get you)|\\b(?:told|asked|wanted|ordered|said)\\b.{0,14}\\byou\\b|\\byou (?:to )?(?:have |already |just )*(?:built|made|drew|painted)\\b|^(?:(?:but|and|so|hey|oh|well) )*(?:how|why|when|who|what|where|did|does|have|has|is|are|was|were|which)\\b|\\bi(?:'m| am|'ve| have| just| once| used to|'ll| will| also| usually| sometimes)* (?:make|made|build|built|building|making|draw|drew|drawing|play|sleep|come)\\b|\\b(?:don'?t|do not|never|not) (?:\\w+ ){0,2}(?:make|build|draw|come|play|sleep|look|leave)\\b"
const FEELS := {
	"happy": {"joy": 0.15, "company": 0.08}, "touched": {"joy": 0.12, "company": 0.2, "you.warmth": 0.04, "you.gratitude": 0.1}, "proud": {"pride": 0.2, "you.warmth": 0.02},
	"curious": {"interest": 0.2, "you.curiosity": 0.08}, "excited": {"interest": 0.2, "joy": 0.14}, "calm": {"calm": 0.15}, "lonely": {"company": -0.12},
	"sad": {"joy": -0.15}, "hurt": {"joy": -0.12, "you.hurt": 0.06}, "annoyed": {"calm": -0.12}, "scared": {"safety": -0.15}, "sorry": {"joy": -0.05, "company": 0.08, "you.warmth": 0.02},
}
const TOPICS := ["like", "i like", "what is", "make", "look up", "topic", "explains", "change", ""]     # you talked ABOUT something

static var _tests: Array = []
static var _short: Array = []
static var _long: RegEx

var lines: Array = []            # the last things said: ["you" or "it", text]
var now := Exchange.new(null)    # what you two are at
var is_speaking := false         # to you, right now
var _m: CatMind
var _wait := -1.0                # seconds until it answers
var _reply := {}
var _asking := false


func _init(mind: CatMind) -> void:
	_m = mind
	now._m = mind


func _f() -> Feelings:
	return _m.feelings


# --- Understanding ---------------------------------------------------------------------------

## How people really type: "im", "ty", "heyyy". Said in full, so nothing has to know all of that.
static func plainly(text: String) -> String:
	if _short.is_empty():
		for word: String in SHORT:
			_short.append([RegEx.create_from_string("(?<![a-z'])" + ("(?<!an )(?<!the )(?<!my )(?<!your )(?<!student )(?<!photo )(?<!and )(?<!no )(?<!their )" if word == "id" else "") + word + "(?![a-z'])"), SHORT[word]])
		_long = RegEx.create_from_string("([a-z])\\1{2,}")
	var said := YourWords.strong_words().sub(text.to_lower(), "", true).replace("’", "'").replace("é", "e").strip_edges()
	for hit in _long.search_all(said): # "sooo", "gooood"
		var one := hit.get_string(1)
		var word := RegEx.create_from_string("[a-z']*" + hit.get_string() + "[a-z']*").search(said)
		if word:
			said = said.replace(hit.get_string(), one + one if Spelling.is_a_word(word.get_string().replace(hit.get_string(), one + one)) and not Spelling.is_common(word.get_string().replace(hit.get_string(), one)) or word.get_string().replace(hit.get_string(), one + one) in ["good", "cool", "need", "see", "sleep", "feel", "look", "all", "soon", "too", "aww", "book", "food", "room"] else one)
	for row: Array in _short:
		said = row[0].sub(said, row[1], true)
	return said


## {"kind", "about"}. kind is "" if it makes no sense to it; about is then a word it doesn't know, or "".
func understand(text: String) -> Dictionary:
	if _tests.is_empty():
		for row: Array in MEANT:
			_tests.append([row[0], RegEx.create_from_string(row[1])])
	var said := plainly(text)
	if Gist.in_need(said):
		return {"kind": "in need", "about": ""}
	if YourWords.name_in(said) != "":
		return {"kind": "name", "about": YourWords.name_in(said)}
	if YourWords.is_private(said):
		return {"kind": "private", "about": ""}
	if _m.whose == "raccoon": # "build something tall": he knows what that is
		var any := YourWords._has("\\b(?:build|make|create|construct|design) (?:me |us )?((?:something|anything|the) (?:really |very |super |so |as )*(?:tall|big|huge|high|giant|enormous|massive|crazy|insane|epic|grand|amazing|impressive|biggest|tallest|highest|craziest|coolest)(?: thing| building)?\\b.*)$", said)
		if any and YourWords._has("\\b(?:big|huge|giant|enormous|massive|crazy|insane|epic|grand|impressive|biggest|craziest|coolest)\\b", any.get_string(1)):
			return {"kind": "build", "about": "mega structure", "building": "mega structure", "words": Gate.cut(Gate.plain(any.get_string(1)), 160)}
		var bent := YourWords._has("\\b(?:build|construct|design|create|make) (?:me |us )?((?:something|anything)\\b.*)$", said)
		if bent and Grown.wish(bent.get_string(1))["is"] and (said.contains("build") or said.contains("construct") or said.contains("design") or Grown.wish(bent.get_string(1)).idea == ""):
			return {"kind": "build", "about": "building", "building": "building", "words": Gate.cut(Gate.plain(bent.get_string(1)), 160)}
		var spans := YourWords._has("\\b(?:build|make|create|construct|design|i want|i need) (?:me |us )?(?:an? |the |some )((?:[a-z]+ ){0,3}bridge)\\b(.*)$", said)
		if spans:
			return {"kind": "build", "about": "bridge", "building": "bridge", "words": Gate.cut(Gate.plain(spans.get_string(1) + spans.get_string(2)), 160)}
		if any:
			return {"kind": "build", "about": "tower", "building": "tower", "words": Gate.cut(Gate.plain(any.get_string(1)), 160)}
	if Movers.wished(said):
		return {"kind": "build", "about": "moving walkway", "building": "moving walkway", "words": Gate.cut(Gate.plain(said), 160)}
	for t: Array in _tests:
		var hit: RegExMatch = (t[1] as RegEx).search(said)
		if hit and t[0] == "sweet" and _is_about_others(said):
			continue
		if hit == null:
			if t[0] == "make" and YourWords._has("\\bmak(?:e|es|ing) (?:me|you|him|her|us|them|it|people|everyone|everybody|somebody|someone|my [a-z]+|your [a-z]+)\\b (?:all |so |really |very |a bit |feel|blush|laugh|cry|smile|happy|sad|mad|angry|nervous|want|think|wonder|hungry|tired|sick|jealous|proud|look|sound|work|easier|better|worse|dizzy|scared|jump|dance|sleepy|curious|crazy|special|mine|yours|up|go|stop|do|say|be|seem)", said):
				continue
			if t[0] == "make":
				var wish := _wished_for(said)
				if wish != "" and YourWords._has(NO_THING, wish) == null and YourWords._has("\\bdo (?:i|we) need\\b|\\b(?:send|spend|save|earn|lend|borrow|pay) " + "(?:an? |some )?" + RegEx.create_from_string("[^a-z ]").sub(wish, "", true) + "\\b", said) == null:
					return {"kind": "make", "about": wish}
			continue
		if t[0] in ["build", "make", "look up", "play", "sleep", "come"] and YourWords._has("\\b(?:don'?t|do not|never|not|won'?t|didn'?t|doesn'?t|stop)(?: \\w+)? $", said.left(hit.get_start())): # "don't make a mess"
			continue
		if t[0] in ["make", "build"] and YourWords._has("\\b(?:does|do|did|will|would|can|could|doesn't|don't) (?:it|he|she|they|that|this|people|cats|the [a-z]+|a [a-z]+|i) $|^(?:it|he|she|they|people|that|this|what|who|which) $|\\b(?:what|who|which) (?:would |could |might )?$", said.left(hit.get_start())):
			continue
		if t[0] in ["make", "build"] and YourWords._has("^(?:make|making|made) (?:me|you|us|him|her|them|people|everyone) (?:to )?(?:all |so |really |very |a bit |feel )*(?:feel|blush|laugh|cry|smile|giggle|happy|sad|mad|angry|nervous|proud|hungry|tired|sick|jealous|better|worse|dizzy|scared|sleepy|curious|crazy|famous|rich|strong|rethink|think|wonder|want|believe|forget|remember|wait|dance|jump|work|stop|special|yours|look (?:good|bad|cool|dumb|stupid)|sound)\\b", said.substr(hit.get_start())):
			continue
		if t[0] in ["make", "build", "play"] and _only_said(said):
			continue
		if t[0] == "make" and YourWords._has("\\bmake (?:it|that|this|them|the [a-z]+(?: [a-z]+)?) (?:(?:less|more|extra|slightly|way|much|even|a bit|a little|a lot|super|really|too|so|not so|as) )+[a-z]+|\\bmake (?:it|that|this|them) (?!better|over|after|under|never|ever|whatever|together)[a-z]{3,}er\\b|\\bmake (?:the|this|that) [a-z]+ [a-z]+er\\b", said): # "make it less sweet"
			return {"kind": "change", "about": "", "how": said, "word": _the_change(said)}
		if t[0] == "build": # a whole building: what it is for, and every word you said about it
			if Deeds._hit("\\b(?:to|next to|near|by|beside|behind|in front of|across from|on|in|inside|at|from|around|outside) (?:(?:the|my|your|this|that|our) (?:[a-z]+ ){0,2})?$", hit.get_string(1).strip_edges() + " ") and _thing_in(hit.get_string(1)) != "" or hit.get_string(1).strip_edges() in ["to the", "to", "next to the"]:
				continue # "a bridge to the library"
			var first := Deeds._hit("^([a-z0-9,' -]{0,40}?)\\b(" + BUILDINGS + ")\\b(.*)$", hit.get_string(1) + hit.get_string(2) + hit.get_string(3))
			if first and Deeds._hit("^,? (?:with|and|that|which|for|on|by|next to)\\b", first.get_string(3)): # "a house with a red roof and a garden"
				hit = first
				return {"kind": "build", "about": _named_for(first), "building": first.get_string(2), "words": Gate.cut(Gate.plain(first.get_string()), 160)}
			if _m.whose == "cat" and hit.get_string(2).begins_with("sculpture") and Deeds._hit("\\b(?:big|huge|giant|large|tall|enormous|massive|colossal|gigantic)\\b", said) == null: # that size the cat makes itself
				continue
			return {"kind": "build", "about": _named_for(hit), "building": hit.get_string(2), "words": Gate.cut(Gate.plain(hit.get_string(1) + hit.get_string(2) + hit.get_string(3)), 160)}
		var about := ""
		for i in range(1, hit.get_group_count() + 1):
			if hit.get_string(i) != "":
				about = _thing_in(hit.get_string(i))
		if t[0] == "make" and about == "":
			var one_of_us := YourWords._has("\\b(?:an?|another|some|two|three) (?:[a-z]+ ){0,2}(cat|kitty|kitten|raccoon)s?\\b", hit.get_string())
			about = one_of_us.get_string(1).replace("kitty", "cat").replace("kitten", "cat") if one_of_us else ""
		if t[0] == "what is" and about == "" and RegEx.create_from_string("\\b(?:this|that|it)\\b").search(said):
			return {"kind": "doing", "about": ""}
		if hit.get_group_count() > 0 and about == "":
			continue
		if t[0] == "make" and YourWords._has(NO_THING, about):
			continue
		if t[0] == "i like" and about.contains(" "): # "i like my coffee black", "i love doing my laundry", "the one where the fireman tells us"
			if YourWords._has("\\b(?:ones?|parts?|scenes?|bits?) (?:where|when)\\b", said):
				continue
			var parts := Array(about.split(" "))
			if parts[0] in ["doing", "having", "eating", "drinking", "getting"] and Kinds.is_a_thing(parts[-1]):
				parts.pop_front()
			if parts.size() > 1 and Kinds.is_a_thing(parts[-2]) and not Kinds.is_a_thing(about) and YourWords._has("^(?:hot|cold|warm|black|white|fresh|sweet|strong|loud|quiet|dark|soft|hard|crispy|big|small|short|long|raw|plain|simple|clean|spicy|wet|dry|fast|slow)$", parts[-1]):
				parts.pop_back()
			about = " ".join(PackedStringArray(parts))
		return {"kind": t[0], "about": about}
	if Gist.is_sad(said):
		return {"kind": "down", "about": ""}
	var known := _known_in(said)
	var gist := Gist.of(said)
	if known != "" and not (gist in ["thanks", "bye", "sorry", "mean"]):
		return {"kind": "topic", "about": known}
	if gist == "mean" and YourWords._has("^(?:and |but |so )*(?:your|my|his|her|their|the|both|everyone|everybody|they|people)\\b(?! (?:face|stuff|work|art|buildings?|drawings?|jokes?|things?))|\\bcan you\\b|\\bcould you\\b|\\bwill you\\b|\\b(?:rainy|it|days|weather|traffic|parts?)\\b", said):
		gist = ""
	if gist in ["sweet", "glad", "dislike", "mean"] and (gist != "glad" and _is_about_others(said) or YourWords._has(SOMEBODY_ELSE, said) and not YourWords._has("\\byou(?:'re|r|rs)?\\b", said)):
		gist = ""
	if gist != "" and not (gist in ["sweet", "glad"] and _a_thing_in(said) != ""):
		return {"kind": gist, "about": ""}
	if _a_thing_in(said) != "": # it never had to do with one, but everybody knows what that is
		return {"kind": "topic", "about": _a_thing_in(said)}
	return {"kind": "", "about": _strange_in(text)}


const SOMEBODY_ELSE := "^(?:(?:and|but|so|because|maybe|i (?:think|heard|guess|know)|well|yes|no)[, ]+)*(?:(?:he|she|they|people|everyone|everybody|nobody|no one|somebody|someone|(?:the |these |those |some |most |all )?[a-z]+s|(?:the |these )[a-z]+s and [a-z]+|my (?!day|week|favou?rite)[a-z]+)(?:'s|'re|'ll|'d)? (?:is|are|was|were|think|thinks|say|says|said|has|have|had|like|likes|love|loves|told|do|does|did|didn't|don't|doesn't|always|never|just|still|really|also|got|gets|look|looks|sound|sounds|seem|seems|want|wants|made|makes)\\b|(?:no one|nobody|everyone) [a-z]+s |it has |[a-z]+ing (?:is|does|can|will|makes)n?'?t?\\b|it's (?:always|never|usually|often|sometimes) )"

## "Trains are so cool": nice, but not about the one who hears it.
static func _is_about_others(said: String) -> bool:
	if YourWords._has(SOMEBODY_ELSE, said) and not YourWords._has("\\byou(?:'re|r|rs)?\\b", said):
		return true
	var one := YourWords._has("^(?:i think |the |my |all )*([a-z' -]{3,24}?) (?:is|are|was|were|looks?|sounds?) ", said)
	return one != null and not one.get_string(1) in ["this", "that", "these", "those", "they", "everything", "your work", "work", "job"] and not one.get_string(1).contains("you") and Takes.sort_of(one.get_string(1)) != ""


## A thing everybody knows, somewhere in a sentence with "a" or "my" before it, or "".
static func _a_thing_in(said: String) -> String:
	var words := said.split(" ", false)
	for i in words.size():
		var one := RegEx.create_from_string("[^a-z'-]").sub(words[i], "", true).trim_suffix("'s").trim_suffix("'")
		if one.length() > 2 and not LITTLE.has(one) and not GOES_ON.has(one) and not YourWords.is_rude(one) and not NOT_MADE.has(one) and not one.ends_with("ing") and not Gist.is_a_feeling(one) and ModelShelf._is_a_thing(ModelShelf._one(one)):
			return ModelShelf._one(one)
	# "a cool rock", "my old clock": said like a thing, and there are models of it
	var after := YourWords._has("\\b(?:an?|my|our|some|his|her|their) ((?:[a-z'-]+ ){0,2}[a-z'-]+)", said)
	if after:
		var some := Array(after.get_string(1).split(" ", false))
		for one: String in some:
			if one.length() > 2 and not YourWords.is_ordinary(one) and not GOES_ON.has(one) and not NOT_MADE.has(one) and not Gist.is_a_feeling(one) and not YourWords.is_rude(one) and not ModelShelf.find(ModelShelf._one(one)).is_empty():
				return ModelShelf._one(one)
	return ""


## "I want a pinball machine", "we could use a fountain here", "a giraffe would be nice": who says that would like to have one. Only for
## things there are, so "i want a break" is something else.
func _wished_for(said: String) -> String:
	for pattern: String in WISHES:
		var plainly := pattern.contains("(?:have|get) (?:an?|some|another)") or pattern.contains("there (?:should")
		var hit := YourWords._has(pattern, said)
		if hit == null:
			continue
		var rest := RegEx.create_from_string("\\b(?:in|on|over|next to|near|by|here|there|right|for|to|from|like|so|but|as|where|around|behind|beside)\\b.*$").sub(hit.get_string(1), "").strip_edges()
		var thing := _thing_in(rest)
		if thing == "" or NOT_MADE.has(thing.get_slice(" ", thing.get_slice_count(" ") - 1)):
			continue
		if Cards.can_make(thing) or not ModelShelf.find(thing).is_empty() or (plainly and not YourWords.is_ordinary(thing)):
			return thing
		for one in Array(thing.split(" ", false)): # there is no "dragon statue", but there are dragons
			if thing.contains(" ") and not YourWords.is_ordinary(one) and not NOT_MADE.has(one) and not Gist.is_a_feeling(one) and ModelShelf._is_a_thing(one):
				return one
	return ""


## "make it less dark, please" -> "less dark"
static func _the_change(said: String) -> String:
	var place := YourWords._has("\\bmake (?:it|that|this|them) ((?:over|across|under|next to|beside|near|behind|in front of|between|around|on top of|inside|outside|by|on|in) (?:the|your|my|a|this|that) [a-z' -]{2,30}?)[.!?]*$", said)
	if place:
		return place.get_string(1)
	var hit := YourWords._has("\\bmake (?:it|that|this|them|the [a-z]+?) (?:look |feel )?((?:(?:less|more|even|like|a|real) )*[a-z]+(?: [a-z]+)?)", said)
	return hit.get_string(1).trim_suffix(" please").trim_suffix(" and").trim_suffix(" instead").trim_suffix(" then") if hit else "different"


## What one says first and doesn't mean much by, if there's more to come.
const FIRST_OF_ALL := "^(?:(?:(?:yes|yeah|yep|yup|ok|okay|no|sure|sure thing|of course|absolutely|totally|exactly|definitely|certainly|great|perfect|awesome|deal|right|alright|all right|fair|fair enough|fair point|got it|i see|works for me|sounds good|good idea|no problem|don't worry|no worries|good question|honestly|to be fair|to be honest|true|that's true|cool|nice|good|excellent|lovely|wonderful|excuse me|me too|same here|same|not at all|not really|maybe|probably|hopefully|luckily|unfortunately|sadly|really|seriously|wow|ha|haha|yikes|ouch|oh no|oh|works|understood|noted|much better|[a-z]+ please|[a-z]+ [a-z]+ please)(?:,? please)?)[.,!?;]+ +)+(?!and you|too\\b|so much|thank)"

## What comes after "make", but isn't a thing: "make yourself at home", "make it neat", "could you do twenty".
const NO_THING := "^(?:(?:two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|[a-z]+teen|[a-z]+ty|a hundred|hundred|by|around|about|under|over|to|at|for|from|if|so|that|this|it|us|me|him|her|them|we|you|your|my|his|yourself|yourselves|myself|ourselves|himself|herself|themselves|up|out|off|on|laundry|dishes|homework|chores?|noise|sense|sure)\\b(?! (?:cats?|dogs?|trees?|flowers?|chairs?|stars?)\\b)|(?:neat|dirty|clean|weird|mild|strange|normal|quick|slow|fast|safe|warm|cold|hot|fair|clear|clearer|nice|perfect|possible|worse|better|smooth|loud|quiet|comfortable|awkward|official|public|permanent|spicy|sweet|soft|easy|hard|simple|short|long|(?:(?:red|blue|green|yellow|pink|purple|orange|white|black|brown|gr[ae]y|big|small|tiny|huge|bigger|smaller|different|other|new|nicer|better) ?)+(?:one)?)$)|\\b(?:calls?|doesn't|don't|isn't|won't|can't|relaxing|behave|decent|hurt|longer|shorter|clearer|straighter|weaker|stronger|darker|brighter|calm|disappear|happen)$"

## Words of making and doing that nobody has to do anything for: "i'll make it work", "make sure it's shut", "let's play it safe".
const ONLY_SAID := "\\bmak(?:e|es|ing) (?:sure|sense|do\\b|believe|peace|(?:a|an|the|my|your|some|any|no|another|such a|one) (?:[a-z]+ )?(?:wish|mistakes?|choices?|difference|detour|break|reservation|appointment|decision|deal|calls?|joke|fuss|scene|mess|living|progress|excuses?|offer|promise|exception|entrance|impression|speech|toast|recovery|lot|habit|effort|killing|fortune|dent)\\b|(?:bad|good|small|big|real|any|more|too much|so much|enough|a lot of) (?:choices?|mistakes?|decisions?|money|noise|progress|sense|friends|small talk)|money|noise|progress|mistakes|friends|fun of|the most of|it (?:work|through|out|up to|home|back|on time|in time|to\\b|quick|fast|snappy|a (?:double|triple|habit|point)|two\\b|three\\b|count|rain or))" \
	+ "|(?<!can )(?<!could )(?<!shall )(?<!should )(?<!will )(?<!would )(?<!when )(?<!if )\\b(?:i|we|they|people|he|she|it|who|everybody|somebody|you)(?:'ll|'d|'ve|'re|'m| will| would| just| always| usually| sometimes| never| somehow| all| both| also| then| rather| better| might| may| had to| used to| tried to| almost| finally| already| still| even)* (?:make|makes|making|made|draw|drew|paint|build|built|building) " \
	+ "|\\b(?:only if|if|when|once|because|since|after|before|until|while|that|whether) (?:i|we|you|they|he|she|it) (?:make|makes|made|do|does|draw|build|play)\\b|\\b(?:it's|it is|that's|like it's|they're|he's|she's) (?:building|making|drawing)\\b" \
	+ "|\\bplay(?:ing)? (?:it (?:safe|cool|by ear)|for (?:the|a|our|my)|dumb|dead|along)\\b|\\bturn (?:left|right|around) (?:at|on|onto|into|after|before|here|there)\\b|\\bgo straight\\b|\\bhow do you make\\b|\\bfeet (?:here|there|up)\\b|\\bfor fun\\b|\\byour name on\\b|\\bparallel\\b|\\broom[- ]temp|\\b(?:bad|good|terrible|great|better|worse|awful) at (?:making|building|drawing)\\b|\\bdid you (?:put|do|add)\\b" \
	+ "|\\b(?:will|'ll|would|did|do|does|to|and|can|could) add (?:one|two|that|this|it)\\b"

static func _only_said(said: String) -> bool:
	return YourWords._has(ONLY_SAID, said) != null and not YourWords._has("\\bi want you to\\b|\\b(?:can|could|will|would) you (?:please |just |also |maybe )*(?:make|build|draw|paint)\\b(?! (?:sure|sense))", said)


## "me a big red dragon please" -> "dragon"
func _thing_in(rest: String) -> String:
	rest = RegEx.create_from_string("^(?:some |a few |the |any )?(?:cool |fun |interesting |more |good )*(?:facts|stuff|things?|information|info|something|anything|pages|pictures|videos|articles) (?:about|on|of|like) (?:an? |the |some )?").sub(rest, "")
	rest = RegEx.create_from_string("^(?:me |us )?(?:an? |the |some )?(?:nice |little |big |small )?(?:big(?:gest)? |huge |tiny )?(?:picture|painting|drawing|sketch|sculpture|statue|model|figure|photo|copy|version) of (?:an? |the |some |my |your )?").sub(rest, "")
	rest = RegEx.create_from_string("\\b(?:around|next to|near|beside|behind|under|inside|over|in|on|by|at|into|onto|against|between|in front of|on top of) (?:the|my|your|our|this|that|here|there|his|her|it)\\b.*$|\\b(?:over|right|up|down|in)? ?(?:here|there)\\b.*$").sub(rest, "")
	rest = RegEx.create_from_string("\\b(?:please|for me|for us|now|today|again|too|and|or|with|because|that|if|when)\\b.*$|[^a-z' -]+").sub(rest, "", true).strip_edges()
	var known := _known_in(rest)
	if known != "":
		return known
	var words := Array(rest.split(" ", false)).filter(func(w: String) -> bool: return not LITTLE.has(w))
	while words.size() > 1 and words[-1] in GOES_ON: # "how clocks work", "what a platypus looks like"
		words.pop_back()
	if words.size() > 1 and words[-2] in ["big", "small", "tiny", "huge", "giant", "large", "tall", "cute", "pretty", "beautiful", "new", "old", "cool", "nice", "whole", "real", "bigger", "smaller", "biggest", "favorite", "own"] and not ModelShelf.is_called(" ".join(PackedStringArray(words.slice(-2)))):
		words = words.slice(-1)
	var thing := YourHands.clean_word(" ".join(PackedStringArray(words.slice(-2))))
	var last := thing.get_slice(" ", thing.get_slice_count(" ") - 1)
	if ModelShelf._one(last) != last and not ModelShelf.find(thing).is_empty(): # one of them
		thing = thing.trim_suffix(last) + ModelShelf._one(last)
	return thing if not YourWords.is_rude(thing) else ""


func _known_in(said: String) -> String:
	var words := said.split(" ", false)
	var clean: Array = Array(words).map(func(w: String) -> String: return RegEx.create_from_string("[^a-z'-]").sub(w, "", true))
	for many: int in [3, 2, 1]:
		for i in clean.size() - many + 1:
			var piece := " ".join(PackedStringArray(clean.slice(i, i + many)))
			if piece.length() < 3 or LITTLE.has(piece):
				continue
			if many > 1 and not LITTLE.has(clean[i]) and not LITTLE.has(clean[i + many - 1]) and ModelShelf.is_called(piece): # a hot air balloon isn't just a balloon
				return piece
			for form: String in [piece, piece.trim_suffix("s") if not (piece.ends_with("as") or piece.ends_with("us") or piece.ends_with("is") or piece.ends_with("ss")) else piece, piece.trim_suffix("es")]:
				if _f().subjects.has(form) or Cards.can_make(form):
					return form
	return ""


## A word it doesn't know. One with a capital letter in the middle of a sentence is likely somebody's name, and nobody's name gets looked up.
func _strange_in(text: String) -> String:
	var best := ""
	var all := text.replace("’", "'").split(" ", false)
	for i in all.size():
		var w := all[i]
		if i > 0 and w[0] != w[0].to_lower() and w != w.to_upper():
			continue
		var word := YourHands.clean_word(w)
		if w.contains("'") or Spelling.is_a_word(word.trim_suffix("s")) and Spelling.is_common(word, 2): # "couldn't" is no thing
			continue
		if word.length() > maxi(best.length(), 4) and not YourWords.is_ordinary(word) and not YourWords.is_rude(word) and not _m._world.words_read.has(word) and not word.contains(" "):
			best = word
	return best


# --- Hearing you -----------------------------------------------------------------------------

const FILLS := "(?:oh|i mean|um+|uh+|hm+|well|so|and|then|ok|okay|please|just|haha|lol|wait|actually|i think|i guess|i suppose|maybe|you know what|cat|raccoon|buddy|dude|bro|man)"
const A_YES := "(?:yes+|yeah+|yea+h?|yep|yup|ya+s*|ye+|yessir|yes sir|aye|si|sure(?: thing)?|for sure|ok(?:ay)?|k+|alright|all right|aight|bet|word|deal|fine|cool|great|perfect|nice|awesome|sweet|good|right|correct|exactly|indeed|certainly|absolutely|definitely|totally|of course|obviously|naturally|mhm+|uh-? ?huh|please(?: do)?|go|go for it|go ahead|go on|do it|do that|make it|make one|make me one|get one|let's do (?:it|that|this)|let's go|let's|why not|sounds (?:good|great|fun|nice|like a plan)|works for me|(?:good|great|nice|cool|awesome) idea|i(?:'d| would) (?:like|love) (?:that|one|it|to)|i want (?:that|one|it|to)|that(?:'d| would) be (?:so |really |very )?(?:great|nice|good|cool|awesome|lovely|amazing|fun|perfect)|i would|i do|i am|i(?:'m| am) (?:very |pretty |totally |quite )?(?:sure|certain|positive|serious)|(?:very|pretty|totally|quite) sure|100(?: percent)?|be my guest|by all means|knock yourself out|if you (?:want|like|insist|say so)(?: to)?|i (?:don't|do not|wouldn't) mind(?: at all)?|(?:fine|okay|ok|good) (?:by|with|for) me|you bet|hell yeah|hell yes|heck yeah|heck yes|(?:that|it)(?:'?s| is) (?:ok|okay|fine|good|alright)|i think so|i guess(?: so)?|i suppose(?: so)?|positive|say no more|make it so|proceed|confirm(?:ed)?|yes please|send it|affirmative|count me in|i(?:'m| am) in)"
const A_NO := "(?:no+|nope|nah+|na+h|nuh-? ?uh|not (?:now|really|today|yet|necessary|needed|this time|right now|interested|at all|a chance|that one|for me|anymore|sure)|no (?:thanks|thank you|need|way|wait|stop|don't|please|not that|no)|never ?mind|nvm|never|skip(?: (?:it|that|this))?|forget (?:it|that|about it|about that)|cancel(?: (?:it|that|this))?|don't(?: (?:do it|do that|bother|you dare|worry about it))?|do not(?: do (?:it|that))?|please (?:don't|do not|stop)|leave (?:it|him|her|them|that)(?: (?:alone|there|be|as it is|like that|standing))?|let it (?:be|stand|stay)|keep (?:it|him|her|them|that)|stop(?: it)?|later|maybe later|(?:some )?other time|another time|(?:some )?other day|another day|i changed my mind|(?:i(?:'d| would) )?rather not|better not|i(?:'m| am) (?:good|ok|okay|fine|not sure|not interested)|we(?:'re| are) good|pass|(?:hard|i'll|i) pass|hell no|heck no|absolutely not|definitely not|of course not|certainly not|please no|i don't(?: (?:think so|want (?:to|that|it|one)|need (?:it|that|one)))?|i do not(?: (?:think so|want (?:to|that|it|one)|need (?:it|that|one)))?|hold on|thanks but no thanks|no thanks i(?:'m| am) good|negative|abort)"

## You were asked something: 1 for yes, -1 for no, in whatever words, 0 if it was neither.
static func agrees(said: String) -> int:
	var bare := said.to_lower().replace("’", "'").strip_edges().rstrip("?!., ")
	for what: Array in [[A_NO, -1], [A_YES, 1]]:
		if YourWords._has("^(?:%s[,. !]+)*%s(?:[,. !]+(?:%s|%s|thanks|thank you|now|today|though|tho|with it))*$" % [FILLS, what[0], what[0], FILLS], bare):
			return what[1]
	return 0


## The same without the slips of your fingers.
func as_meant(text: String) -> String:
	if YourWords.name_in(plainly(text)) != "":
		return text
	var right := Spelling.mend(plainly(text), _m.refer.names(), text)
	var words := text.replace("’", "'").split(" ", false)
	for i in range(1, words.size()): # a name keeps its capital letter
		var bare := words[i].lstrip("\"'([").rstrip("\"').,!?])")
		if bare.length() > 1 and bare[0] != bare[0].to_lower() and bare != bare.to_upper():
			var at := RegEx.create_from_string("\\b%s\\b" % Senses._escaped(bare.to_lower())).search(right)
			if at:
				right = right.left(at.get_start()) + bare + right.substr(at.get_end())
	return right


## You ask or say something about one of the things here, or tell it which one you meant.
func _it_is_about_one(said: String, meant: Dictionary) -> bool:
	var told := _m.refer.answers(said)
	if told.is_empty():
		told = _m.refer.asks(said)
		if told.is_empty():
			return false
		var plain := _m.smalltalk.hears(said, {})
		if plain.get("firm", false) and plain.score >= 0.97: # "what's that noise" is about no thing here
			return false
		if told.what in ["praise", "unkind", "like it", "done", "why"] and orders_in(said).any(func(o: Dictionary) -> bool: return o.what in ["change", "move", "apart", "name", "turn", "bring", "make", "build"] and (not o.has("plain") or told.what in ["praise", "unkind"])): # "it's too small, make it bigger"
			return false
		if (told.what in Referring.WEAK or told.has("offers")) and (not orders_in(said).is_empty() or _m.smalltalk.hears(said, {}).get("score", 0.0) >= 0.75):
			return false
	meant.told = told
	meant.about = told.about
	if told.what == "praise" and told.get("nice", false):
		_it_matters({"kind": "sweet", "about": ""})
	meant.kind = "thing"
	return true


## What people say every day. Changes meant if this is something it knows an answer to.
func _listen(said: String, meant: Dictionary, alone: Dictionary) -> void:
	var saying := _m.smalltalk.hears(said, _m.refer.names())
	if meant.kind in ["name", "in need", "thing", "change"] and not (meant.kind == "change" and saying.get("firm", false) and saying.score >= 0.97) or _f().you.hurt > 0.9:
		return
	if saying.is_empty() or meant.kind in ["explains", "no idea"] and (saying.score < 0.97 or said.split(" ", false).size() < 3):
		return
	if _m.sharing.mad > 0.45 and saying.kind in ["hello", "hello evening", "good morning", "long time", "i missed you", "it is me", "are you happy", "status"]: # that comes first now
		meant.kind = "hello" if not saying.kind in ["are you happy", "status"] else "how"
		meant.about = ""
		return
	var goes_on: bool = now.is_open() and meant.kind in ["why", "again", "more", "really", "too", "no", "yes", "please", "listens"]
	var knows: bool = meant.kind in ["topic", "like", "i like", "what is", "wonders", "look up"] and meant.about != "" and not Spelling.is_common(meant.about)
	if alone.kind in ["like", "i like", "what is", "wonders", "make"] and alone.about != "" and Kinds.is_a_thing(alone.about):
		knows = true
	var enough := 0.97 if goes_on else (0.86 if knows else (Ear.LIKELY if alone.kind in ["", "topic", "doing", "how", "listens", "wonders", "like", "what is", "i like", "yes", "no", "made", "me", "love", "sweet", "bored", "glad", "other", "learned", "plans", "hello", "who"] else 0.74))
	if saying.score < enough or alone.kind in ["down", "mean", "sorry"] and saying.score < 0.97:
		return
	meant.saying = saying
	if meant.kind == "private" and saying.kind != "birthday": # it answers, but keeps it to itself
		return
	meant.kind = Smalltalk.AS_KIND.get(saying.kind, "talk")
	meant.about = ""


## "Can I call you Mochi?" "What should I call you?" - "Mochi." From then on that's its name, and it comes when you say it.
func _names_me(said: String) -> bool:
	var bare := said.rstrip("?!., ")
	var hit := YourWords._has("^(?:so |ok |hey |well |from now on |then |maybe |hm |i think )*(?:(?:can|could|may|should) i (?:just )?(?:call|name) you|i(?:'ll| will| want to| would like to|'d like to|'m going to|'m gonna|'m) (?:just )?(?:call|name|calling|naming) you|your (?:new |real )?name (?:is|should be|will be)(?: now)?|you(?:'re| are) (?:now )?(?:called|named)|you look like an?|let's call you) ([a-z][a-z' -]{1,20}?)(?: now| from now on| instead| then| if that's ok| okay)*$|^([a-z][a-z'-]{2,16}) (?:suits|fits) you(?: better| well| more)?$", bare)
	var x := (hit.get_string(1) + hit.get_string(2)).strip_edges() if hit else ""
	if _f().age - _named_at < 50.0 * maxf(_m.pace, 1.0) and YourWords._has("^(?:so |and |but )*(?:do (?:you|u) like (?:it|that|your (?:new )?name|the name)|is (?:it|that) (?:ok|okay|good|fine|a good name)|how do you like (?:it|your name)|does it fit|you like it)(?: now)?$", bare):
		_later(_f().pick("yes. it's round in the middle.|yes. nobody else has it. i checked." if _m.whose == "cat" else "like it? i'm having it carved.|it's got swing. so yes."), "happy", "nothing", "", 0.6, {"kind": "talk"})
		return true
	if hit == null and _f().age < _name_me_until:
		var only := YourWords._has("^(?:um+ |uh+ |hm+ |ok |maybe |how about |what about |i'll say |i think )*([a-z][a-z'-]{1,16}(?: [a-z][a-z'-]{1,12})?)$", bare)
		x = only.get_string(1) if only and not only.get_string(1) in ["yes", "no", "nothing", "never mind", "i don't", "dunno", "ok", "okay", "wait", "that's cute", "i know", "not sure"] and not only.get_string(1).begins_with("i ") else ""
	_name_me_until = -1.0
	if YourWords._has("^(?:so |ok |hey |and |but )*(?:what (?:should|can|do|may) i (?:call|name) you|(?:do you|don't you) (?:have|want) a (?:real |proper |better |new )?name|can i (?:give you a name|name you)|i(?:'ll| want to| will) (?:give you a name|name you)|(?:i mean )?do you have a real name|you need a (?:real |proper )?name)$", bare):
		_name_me_until = _f().age + 60.0 * maxf(_m.pace, 1.0)
		_later(_f().pick("%s. but you may give me another one. say one.|only cat, so far. do you have one for me? say it.".replace("%s", _m.given if _m.given != "" else "cat") if _m.whose == "cat" else "%s. unless you've got something with more swing. say it.|depends. what have you got? make it good.".replace("%s", _m.given if _m.given != "" else "raccoon")), "idea", "nothing", "", 0.6, {"kind": "talk"}, "own")
		return true
	if x == "" or x in ["cat", "raccoon", "a", "the", "later", "back", "that", "it", "this", "crazy", "cute", "tired", "sad", "happy"] or x.split(" ").size() > 2 or hit and bare.contains("look like a") and Takes.sort_of(x) != "":
		return false
	if YourWords.is_rude(x) or sayable(x) == "":
		_later("hm. say another one." if _m.whose == "cat" else "nice try. another one.", "plain", "nothing", "", 0.5, {"kind": "talk"}, "own")
		_name_me_until = _f().age + 60.0 * maxf(_m.pace, 1.0)
		return true
	_m.given = x
	_named_at = _f().age
	_f().feel("you gave it a name", {"joy": 0.3, "company": 0.25, "pride": 0.15, "you.warmth": 0.08, "you.trust": 0.05}, "%s gave me a name. %s. I said it a few times when nobody was there. It fits." % [Senses._first(_f().your_name()), x.capitalize()])
	_later(_f().pick(("%s. ... %s. oh. that's me now. i like how it lands.|%s? i turned around before i knew it. so it's right." if _m.whose == "cat" else "%s! i can see it on a sign already. big letters.|%s. yes. that's a name with a roof on it.").replace("%s", x)), "happy", "nothing", "", 0.6, {"kind": "talk"})
	return true


var _wish := {}                 # you want something made and didn't say what: {"verb", "until"}

## "Can you build me something?" Then it wants to know what.
var _times := 1               # how many of it you want


static func _number(word: String) -> int:
	return {"two": 2, "2": 2, "a couple": 2, "a couple of": 2, "both": 2, "three": 3, "3": 3, "a few": 3, "several": 3, "four": 4, "4": 4, "five": 5, "5": 5, "six": 6, "6": 6}.get(word, 1)


## "Can you make two?" "Another one, too." "No, just one." about what you just ordered.
func _counts(said: String) -> bool:
	var p := _m.refer.waited_for()
	if p.get("kind", "") in ["plan", "request"] and _f().you.hurt <= 0.7:
		var it := str(p.about).trim_prefix("the ")
		var plain := YourWords._has("^(?:no+,? |ok,? |actually,? |wait,? |you know what,? |hm+,? )*(?:just|only) (?:an? |the )?(?:normal |plain |simple |regular )?%s(?: is (?:fine|enough))?(?: please)*$|^(?:no+,? |ok,? |(?:never ?mind|nvm),? |hm+,? |actually,? |you know what,? |wait,? )*(?:keep it|make it|just make it) (?:simple|plain|normal|basic)$" % it, said.rstrip("?!., "))
		if plain or p.ref.has("was") and YourWords._has("^(?:no+,? |ok,? |actually,? |wait,? |hm+,? |oh,? |never ?mind,? )*(?:(?:that's|that is|it's|this is) (?:a bit |way |maybe |kinda |just )*too much|take (?:that|it) back|take that off(?: again)?|undo(?: that| it)?|not that(?: part)?|without that|leave (?:it|that) (?:how it was|off|out)|(?:put|change|make) it back|(?:it was|the old one was) better before|go back|i liked it better before)$", said.rstrip("?!., ")):
			p.ref.words = it if plain else p.ref.was
			p.ref.erase("was")
			_later(_f().pick(("okay. only %s, then. it can breathe better that way.|back to how it was. it liked that more, too." % Cards.the(it) if plain else "okay. i take that off again.|back to how it was. good. it was a bit full.") if _m.whose == "cat" else ("just %s. fine. a classic.|plain. okay. i can do plain. with effort." % Cards.the(it) if plain else "undone. like it never happened.|okay, off it comes. i was fond of it, though.")), "plain", "nothing", "", 0.6, {"kind": "talk"})
			return true
	if p.get("kind", "") != "plan" or not is_same(p.who, _m) or _f().you.hurt > 0.7:
		return false
	var bare := said.rstrip("?!., ")
	var cat := _m.whose == "cat"
	var more := YourWords._has("^(?:hey |ok |oh |and |so |but |actually |wait |maybe |please |can you |could you |will you |i want |i'd like |let's |do |make |have |how about |give me |also )*(two|three|four|five|six|2|3|4|5|6|a couple|a few|both)(?: of (?:them|those|it|these))?(?: please| maybe| instead| too)*$", bare)
	if more:
		p.ref.times = _number(more.get_string(1))
		_later(_f().pick(("%s. then none of them is alone.|%s of them. okay. each one gets its own face." if cat else "%s! now we're talking.|%s. i'll line them up like soldiers.") % [more.get_string(1), more.get_string(1)]), "happy", "nothing", "", 0.6, {"kind": "talk"})
		return true
	if not YourWords._has("^(?:joke|sing|song|stor|secret|something weird|learned|another fact|riddle|remark)", _m.smalltalk.last_kind) and YourWords._has("^(?:ok |oh |and |can you |could you |please |maybe |make |do |i want )*(?:make )?(?:me )?(?:another|one more|a second|yet another)(?: one)?(?: of (?:them|those|it))?(?: too| please| as well)*$", bare):
		p.ref.times = mini(int(p.ref.get("times", 1)) + 1, 6)
		_later(_f().pick("one more. then they have each other.|another one. okay. it'll be a cousin, not a twin." if cat else "one more! i like how you think.|another one. at this rate i need a shelf."), "happy", "nothing", "", 0.6, {"kind": "talk"})
		return true
	if YourWords._has("^(?:no+ |ok |oh |wait |actually |and |but |i want |make |i meant? |i only want )*(?:just|only) (?:the )?one(?: of (?:them|those))?(?: is (?:enough|fine))?(?: please)*$|^one is (?:enough|fine|plenty)$", bare):
		p.ref.times = 1
		_later(_f().pick("one. good. one gets looked at more.|only one. then it's the one." if cat else "one. fine. a limited edition.|just the one. makes it worth more."), "plain", "nothing", "", 0.6, {"kind": "talk"})
		return true
	return false


## "Draw a picture of us", "paint me", "draw yourself": it knows who that is.
func _pictures_us(said: String) -> bool:
	const WHO := "(us|(?:me and (?:you|him|the (?:cat|raccoon)))|(?:you and me)|me|myself|you|yourself|him|(?:the )?(?:raccoon|cat)|(?:both|the two) of (?:us|you)|you two|all of us|the three of us|you and (?:him|me|the (?:cat|raccoon)))"
	var hit := YourWords._has("^(?:hey |ok |so |please |now |and |then |can you |could you |will you |would you |i want you to |maybe |i want |you should )*(draw|paint|make|do|sketch|sculpt|build)(?: me| us)? (?:(?:an? |the |another )?(?:[a-z]+ )?(picture|drawing|painting|portrait|sketch|statue|sculpture|figure|bust) (?:of|with) )?" + WHO + "( together)?(?: please| now)*$", said.rstrip("?!., "))
	if hit == null or hit.get_string(2) == "" and not hit.get_string(1) in ["draw", "paint", "sketch", "sculpt"] or _f().you.hurt > 0.7:
		return false
	var cat := _m.whose == "cat"
	var i := "cat" if cat else "raccoon"
	var he := "raccoon" if cat else "cat"
	var who := hit.get_string(3).trim_prefix("the ")
	var says := ""
	var it := ""
	if who in ["you", "yourself"] or who == i:
		it = i + " portrait"
		says = "me? then i have to look at myself for a while. okay.|a picture of me. i'll start with the ears. they're nearly everything." if cat else "me? finally somebody asks for real art.|a portrait of me. i'll need a bigger canvas."
	elif who in ["him", "raccoon", "cat"]:
		it = he + " portrait"
		says = "him. okay. he never holds still. i'll do it from memory.|yes. i'll make the tail longer than it is. he'll like that." if cat else "the cat? easy. it hasn't moved since tuesday.|sure. one circle, two triangles, one deep sigh."
	elif who in ["me", "myself"]:
		it = "human portrait"
		says = "you? yes. hold still a bit. i'll start with your eyes.|a picture of you. i'll make you tall. you are tall." if cat else "you! excellent. chin up. other chin.|a portrait of you. i'll be kind. i'll be very kind."
	else:
		it = "friends"
		says = "us. on one picture. yes. we'll stand close, so we fit.|all in one picture. i'll put you in the middle. it's warm there." if cat else "us! yes! i'm the tall one, though. artistic freedom.|a group picture! nobody blink. too late."
	var one := _m.deeds.weigh("make" if hit.get_string(2) in ["statue", "sculpture", "figure", "bust"] or hit.get_string(1) in ["sculpt", "build"] else "draw", "flower", "")
	if not one.ok:
		return false
	one.about = it
	_later(_f().pick(says), "happy", "nothing", it, 0.6, {"kind": "order", "ones": [one], "about": it})
	_reply.ones = [one]
	return true


## "Paint something for my mom": it asks what she likes. "Make something for the raccoon": it knows what he likes.
func _for_somebody(said: String) -> bool:
	const THING := "(?:something|anything|a present|a gift|a surprise|a picture|a drawing|a painting|a sculpture|a card)(?: nice| cool| cute| special| pretty| small| little| really nice)*"
	var hit := YourWords._has("^(?:hey |ok |so |please |now |and |then |can you |could you |will you |would you |i want you to |maybe |you should |let's )*(build|make|create|draw|paint|sculpt)(?: me| us)? " + THING + " (?:for|to give(?: to)?) ((?:my|our|the|a) [a-z]+(?: [a-z]+)?|him|her|them|[a-z]+)(?:'s birthday| for (?:his|her|their) birthday)?(?: please| too| now)*$", said.rstrip("?!., "))
	if hit == null or _f().you.hurt > 0.7 or hit.get_string(2) in ["me", "us", "you", "yourself", "fun", "free", "once", "later", "tomorrow", "real", "now"]:
		return false
	var cat := _m.whose == "cat"
	var whom := hit.get_string(2)
	var o: CatMind = _m._world.other_of(_m.whose)
	var me := whom.trim_prefix("the ") in (["cat", "kitty"] if cat else ["raccoon"])
	if me:
		o = _m
	if o and me or o and whom.trim_prefix("the ") in (["raccoon", "him"] if cat else ["cat", "kitty", "him", "her", "them", "it"]):
		var likes := o.feelings.favorite()
		if likes == "" or not Cards.can_make(likes):
			likes = "flower"
		if _m.deeds.weigh("draw" if hit.get_string(1) in ["draw", "paint"] else "make", likes, said).ok:
			var one := _m.deeds.weigh("draw" if hit.get_string(1) in ["draw", "paint"] else "make", likes, said)
			var it := Cards.a(likes)
			if me:
				_later(_f().pick(("for me? then %s. i never made something for me before.|me? oh. %s, then. i'll act surprised." if cat else "for me? from me? %s! i know my taste.|a present to myself. %s. i'm worth it.") % [it, it]), "happy", "nothing", likes, 0.6, {"kind": "order", "ones": [one], "about": likes})
			else:
				_later(_f().pick(("%s. he looks at those when he thinks nobody sees.|%s, for him. i'll put it where he walks past." if cat else "%s. the cat stares at those for hours. easy.|%s! don't tell the cat. well, it knows. it always knows.") % [it, it]), "happy", "nothing", likes, 0.6, {"kind": "order", "ones": [one], "about": likes})
			_reply.ones = [one]
			return true
	var to := whom
	if to.begins_with("my "):
		to = "your " + to.trim_prefix("my ")
	elif to.begins_with("our "):
		to = "your " + to.trim_prefix("our ")
	_wish = {"verb": hit.get_string(1), "until": _f().age + 90.0 * maxf(_m.pace, 1.0)}
	var she := {"mom": "she", "mother": "she", "grandma": "she", "sister": "she", "girlfriend": "she", "wife": "she", "daughter": "she", "aunt": "she", "dad": "he", "father": "he", "grandpa": "he", "brother": "he", "boyfriend": "he", "husband": "he", "son": "he", "uncle": "he", "him": "he", "her": "she"}
	var who: String = she.get(to.get_slice(" ", to.get_slice_count(" ") - 1), "they")
	var does := "do" if who == "they" else "does"
	_later(_f().pick(("for %s? yes. what %s %s like?|oh. for %s. then it has to be soft. what %s %s like?" if cat else "for %s? say no more. well, say a bit more. what %s %s like?|%s gets the good stuff. what %s %s like?") % [to, does, who, to, does, who]), "happy", "nothing", "", 0.6, {"kind": "talk"}, "own")
	return true


func _asks_for_something(said: String) -> bool:
	var hit := YourWords._has("^(?:hey |hi |ok |so |please |cat |raccoon |now |then |and |but |i need you to |i want you to |i'd like you to |(?:can|could|will|would) (?:you|u) (?:please |maybe )?|you should |i want to ask you to )*(build|make|create|draw|paint|sculpt|craft)(?: me| us)? (?:something|a thing|some stuff|a building|a sculpture|a picture|a drawing|a painting|a statue|a structure|a gift|a present|sth|smth|something for me)(?: for (?:me|us))?(?: cool| nice| new| fun| pretty| awesome| special| big| else)*(?: for (?:me|us))?(?: please| now| today| then)*$", said.rstrip("?!., "))
	if hit == null or _f().you.hurt > 0.7:
		return false
	_wish = {"verb": hit.get_string(1), "until": _f().age + 70.0 * maxf(_m.pace, 1.0)}
	_later(_f().pick("yes. what should it be?|for you? yes. big or small? soft or pointy?|what do you miss here? then i make that." if _m.whose == "cat" else "always. what'll it be?|finally, a customer! what do you want? think big.|sure. give me one word. i'll do the rest."), "happy", "nothing", "", 0.6, {"kind": "talk"}, "own")
	return true


## What you answer to that, as an order.
func _the_wish(said: String) -> String:
	if _wish.is_empty() or _f().age > float(_wish.until):
		_wish = {}
		return ""
	var bare := said.rstrip("?!., ")
	if YourWords._has("^(?:um+ |uh+ |hm+ |well |oh |i |just |ok )*(?:(?:don't|do not) (?:know|care|mind)|idk|dunno|no idea|anything|whatever|surprise me|you (?:choose|pick|decide)|your (?:choice|pick)|up to you|something (?:nice|cool|fun|pretty|big|small|cute)|not sure|what(?:ever)? you (?:want|like))\\b.*$", bare):
		_wish = {}
		return "surprise me"
	bare = RegEx.create_from_string("^(?:(?:well|oh|um+|so|and|i think|i guess|hm+),? )*(?:she|he|they|it)(?:'s|'re| is| are)? (?:really |just |always |also |totally )*(?:likes?|loves?|adores?|collects?|into|is into|are into|a fan of|obsessed with|wants?)(?: a lot of| all kinds of)? ").sub(bare, "")
	var hit := YourWords._has("^(?:um+,? |uh+,? |hm+,? |well,? |oh,? |ok,? |yes,? |yeah,? |maybe |like |i was thinking(?: about| of)? |i(?:'m| am) thinking(?: about| of)? |i think |how about |what about |something like |perhaps |i(?:'d| would) (?:like|love) |i want |i need |it could be |it should be |let's (?:do|say|go with) |go for |just |make it |of |about )*((?:an? |some |the |my |two |three |a few )?[a-z][a-z' -]{1,60}?)(?: please| i think| i guess| maybe| or something| or so)*$", bare)
	var verb := str(_wish.verb)
	if hit and hit.get_string(1).split(" ").size() < 12 and not hit.get_string(1) in ["no", "nothing", "never mind", "nevermind", "yes", "ok", "okay", "wait", "big", "small", "soft", "pointy", "both"] \
			and YourWords._has("^(?:you|i|he|she|it|we|they|why|what|who|how|when|where|do|did|can|are|is|this|that)\\b", hit.get_string(1)) == null and _thing_in(hit.get_string(1)) != "":
		_wish = {}
		return "%s %s" % [verb, hit.get_string(1)]
	return ""


const BUILT := "\\b(?:house|home|library|castle|tower|building|cafe|shop|store|museum|school|theater|theatre|temple|bridge|rollercoaster|tree ?house|barn|hut|cabin|palace|room|hall|station|garden|park|zoo|restaurant|bakery|arcade|stadium|church|hotel|lighthouse|fort|tunnel|maze|village|observatory|greenhouse|pyramid|igloo|bar|club|gym|hospital|bank|jail|prison|mansion|villa|skyscraper|aquarium)s?\\b"
var _ideas := []                # what you two thought of out loud: phrases, the newest last
var _ideas_at := -1e6
var _favorite := -1             # the one it would pick

## "I have an idea for a building" "a library shaped like a fish" "or a treehouse" "which one would you pick?" "ok, let's do that".
## The order it comes to, "?" if that's answered already, or "".
func _ideas_of_yours(said: String) -> String:
	var f := _f()
	var cat := _m.whose == "cat"
	if f.age - _ideas_at > 100.0 * maxf(_m.pace, 1.0):
		_ideas = []
		_favorite = -1
	var bare := said.rstrip("?!., ")
	if YourWords._has("\\b(?:have|had|got|here's|here is|with) (?:an|another|some|a (?:good|great|cool|crazy|new|weird|better)) ideas?\\b|\\bwhat (?:should|could|shall) (?:we|you) (?:build|make|do) next\\b|\\blet's (?:think of|brainstorm|come up with)\\b", bare):
		_ideas = []
		_favorite = -1
		_ideas_at = f.age
		return ""
	if _ideas_at < -1e5 or f.age - _ideas_at > 100.0 * maxf(_m.pace, 1.0):
		return ""
	var row := func(as_cat: String, as_raccoon: String, ask := "") -> String:
		_ideas_at = f.age
		_later(f.pick(as_cat if cat else as_raccoon), "idea", "nothing", "", 0.6, {"kind": "talk"}, ask)
		return "?"
	var detail := YourWords._has("^(?:(?:and|also|oh|plus|maybe|it should have|it has|it needs|it would have|but)[, ]+)*(?:with|it has|it needs|it should have|it would have|has) ((?:an? |the |some |lots of |two |three |many )?[a-z][a-z' -]{2,34})$", bare)
	var one := YourWords._has("^(?:(?:ooh?|or|and|maybe|like|how about|what about|also|hm+|um+|uh|wait|no|yes|yeah|ok|well|it's|just|we could (?:build|make|do)|perhaps|even better|then)[, ]+)*((?:an?|some|two|three|many|lots of) (?!lot\\b|bit\\b|little\\b|few\\b|good\\b|idea|question|while\\b|minute|second|moment)[a-z][a-z' -]{2,60})$", bare)
	if not _ideas.is_empty() and (detail or one and not YourWords._has("\\b(?:or|instead|how about|what about|even better)\\b", bare) and YourWords._has(BUILT, _ideas[-1]) and not YourWords._has(BUILT, one.get_string(1))):
		var more := sayable((detail if detail else one).get_string(1))
		if more.length() < 36:
			_ideas[-1] += (" and " if _ideas[-1].contains(" with ") else " with ") + more
			return row.call("with %s. yes. now it has a face.|%s in it. then i'd go in there every day.|%s. good. what does one hear in there?" % [more, more, more], "with %s! drawing it in. what else?|%s? you're costing me a fortune. love it.|%s. obviously. what kind of building hasn't one?" % [more, more, more])
	if one and one.get_string(1).split(" ").size() < 11 and _thing_in(one.get_string(1)) != "":
		var x := sayable(one.get_string(1))
		if x.length() > 44:
			x = Cards.a(_thing_in(x))
		_ideas.append(x)
		if _ideas.size() == 1:
			return row.call("%s. oh. i can already see it from the side. more?|%s? i closed my eyes, and there it was.|%s. yes. and what's it like inside?" % [x, x, x], "%s! bold! writing it down. what else?|%s? now we're talking. more!|%s. my paws are itching already." % [x, x, x])
		return row.call("or %s. hm. now i want both.|%s, too? my head has rooms for that.|%s. that one makes a different noise in me." % [x, x, x], "%s?! even better! or worse! i love it.|%s. okay, now it's getting hard to choose.|or %s. you're on fire. more!" % [x, x, x])
	if _ideas.is_empty():
		return ""
	if YourWords._has("\\b(?:which|what)\\b.*\\b(?:pick|choose|like|prefer|favou?rite|best|better|go with|think|first)\\b|^(?:which|which one|so which|you (?:pick|choose|decide)|your (?:pick|choice|call))$", bare):
		_favorite = _m._rng.randi() % _ideas.size() if _favorite < 0 else _favorite
		var x: String = _ideas[_favorite]
		return row.call("%s. it stayed in me the longest. should we?|%s, i think. it's the one that looked back at me. yes?" % [x, x], "%s. no question. say yes, and i start.|%s! the others can be number two. should i?" % [x, x], "own")
	var nth := YourWords._has("\\b(?:the )?(first|second|third|last|other)(?: one| idea)?$", bare)
	if nth:
		var i: int = {"first": 0, "second": 1, "third": 2, "last": _ideas.size() - 1, "other": (maxi(_favorite, 0) + 1) % _ideas.size()}[nth.get_string(1)]
		_favorite = clampi(i, 0, _ideas.size() - 1)
	if nth or agrees(bare) == 1 or YourWords._has("^(?:(?:ok(?:ay)?|yes|yeah|yep|sure|cool|great|perfect|alright|deal|fine|nice|and|then|ha|haha)[,. ]*)*(?:(?:let's|let us|can we|we should|you should|please|can you|go|just)[, ]+)*(?:(?:do|build|make|try|go with|take|start(?: with)?|for) (?:that|it|this|them)(?: one)?|do it|build it|start|go for it|sounds good|go ahead)?(?: then| please)?$", bare):
		var x: String = _ideas[_favorite if _favorite >= 0 else _ideas.size() - 1]
		_ideas_at = -1e6
		return "build %s" % x if YourWords._has(BUILT, x) else "make %s" % x
	return ""


var _name_me_until := -1.0
var _named_at := -1e6
var _wants_place := {}          # "can we move it somewhere nicer?": it asked you where to

## What you say in passing, as the order it is: "is it gonna have stairs?", "no wait, next to the tree", "by the door maybe".
## Something it's about to make for you, and you changed your mind: "no wait, a unicorn", "actually make it chocolate", "with candles
## on it". What you mean, said in full, or "".
func _the_order_again(said: String) -> String:
	if not now.is_open():
		return ""
	var p := _m.refer.waited_for()
	if p.is_empty():
		return ""
	const WAITS := "(?:(?:no+|wait|hold on|hm+|um+|oh|ooh|sorry|actually|scratch that|on second thought|never ?mind|nvm|i changed my mind|i mean|i meant|not that|instead|forget that|or|maybe|you know what|ok|and|but|then|also|please|can you|could you)[,. ]+)"
	var bare := said.rstrip("?!., ")
	var it := str(p.about).trim_prefix("the ")
	var verb := "build" if _m.whose == "raccoon" and _m.deeds.latest.get("what", "") == "build" else "make"
	var other := YourWords._has("^%s*(?:make (?:me |it (?:into )?|that )?|build (?:me |it )?|do |i(?:'d| would) (?:rather|prefer|like)(?: have)? |i want |let's do |how about |what about )?((?:an?|some) (?!bit|little (?:bit|more)|lot|different (?:one|color))[a-z].{1,60}?)(?: instead| please| rather| then)*$" % WAITS, bare)
	if other and YourWords._has("^(?:hm+ |um+ |oh )*(?:no|wait|hold|sorry|actually|scratch|on second|never|nvm|i changed|i mean|not that|instead|forget|you know what|make it)\\b| instead\\b", bare) and not YourWords._has("^(?:and|also)\\b", bare):
		_lets_go_of(it)
		return "%s me %s" % [verb, other.get_string(1)]
	var them := YourWords._has("^%s*(?:make|paint) (?:him|her|them) ((?:%s|%s)\\b.*)$" % [WAITS, LOOKS, "|".join(PackedStringArray(Reader.COLORS.keys()))], bare) # "make him purple": the goat
	if them:
		return "make it " + them.get_string(1)
	var into := YourWords._has("^%s*(?:make|do) it (?!an? |some |bigger|smaller|taller|for )([a-z][a-z' -]{2,30})$" % WAITS, bare)
	if into:
		var how := RegEx.create_from_string("^(?:(?:look|be|feel|so|as|more|really|very|extra|super|a bit|a little|way|much|all)\\b ?)+").sub(into.get_string(1), "")
		if how == "" or _is_a_plain_look(how):
			return ""
		return "make the %s with %s" % [it, how]
	var with := YourWords._has("^%s*((?:with|without|over|across|made of|made out of|out of|on top of|under|in front of|around|inside|between) (?:an? |the |some |lots of |many |two |three |no )?[a-z].{1,60})$" % WAITS, bare)
	if with and not YourWords._has("^(?:with|without) (?:you|me|us|him|it)$", with.get_string(1)):
		if YourWords._has("^(?:over|across|on top of|under|in front of|around|inside|between) (?:the|your|that|this|my) ", with.get_string(1)): # "build a bridge." "over the river."
			return "put it " + with.get_string(1)
		return "make the %s %s" % [it, with.get_string(1)]
	var by_size := YourWords._has("^(?:and |maybe |but |like |about |at least |make it )*((?:as|just as) (?:tall|big|high|small|long|wide|large|tiny) as .{3,40}|(?:taller|bigger|higher|smaller|longer|wider) than .{3,40})$", bare)
	if by_size:
		return "make the %s with %s" % [it, by_size.get_string(1)]
	var too := YourWords._has("^(?:oh |ok |yes |yeah |then )*(?:and|plus|also|and also|and maybe|maybe also|oh and)(?: with)? ((?:an? |some |lots of |two |three |four |many |a lot of )(?!bit\\b|little bit|lot\\b|few\\b|second|minute|question|joke|story|song|nap|hug|snack|break)[a-z][a-z' -]{1,30}?)(?: please| too| as well| maybe)*$", bare)
	if too and not NOT_MADE.has(too.get_string(1).get_slice(" ", too.get_string(1).get_slice_count(" ") - 1)) and _m.refer.pick(too.get_string(1), [], false).items.is_empty():
		return "make the %s with %s" % [it, too.get_string(1)]
	var bits := YourWords._has("^(?:oh |ok |yes |yeah |then )*(?:and|plus|also|with)(?: maybe| also)? ([a-z]{3,16}s)(?: too| please)*$", bare)
	if bits and not bits.get_string(1) in ["thanks", "always", "besides", "sometimes", "perhaps", "this", "cats", "yours", "lots", "kisses"] and not NOT_MADE.has(bits.get_string(1)) and _thing_in(bits.get_string(1)) != "":
		return "make the %s with %s" % [it, bits.get_string(1)]
	var none := YourWords._has("^no ([a-z]{3,16})$", bare)
	if none and not NOT_MADE.has(none.get_string(1)) and not none.get_string(1) in ["thanks", "thank", "problem", "worries", "clue", "offense", "sorry", "wait", "stop", "way", "one", "more", "never", "please", "really", "maybe", "hurry", "rush", "need", "matter", "kidding", "smaller", "bigger", "taller"] and _thing_in(none.get_string(1)) != "":
		return "make the %s without %s" % [it, none.get_string(1)]
	var off := YourWords._has("^(?:please |just |also |ok |oh )*(?:(?:but|and|with|only) no|no(?= [a-z]+(?: [a-z]+)? (?:though|please|on it)$)|(?:but |and )?(?:without|skip the|leave out the|leave off the|not too much|less|take off the|take out the|remove the)) ([a-z]+(?: [a-z]+)?)(?: please| though| on it| on top)*$", bare)
	if off and not YourWords._has("^(?:way|problem|worries|thanks|idea|one|clue|more|rush|need|hurry|matter|reason|kidding|joke|offense|you|me|it|that|talking|noise)\\b", off.get_string(1)):
		return "make the %s without %s" % [it, off.get_string(1)]
	var more := YourWords._has("^%s*(?:add|put|give (?:it|him|her)|use) ((?!another|one more|it |that |them |this )[a-z][a-z' -]{2,40}?)(?: to it| on it| on top(?: of it)?| please| too| as well)*$" % WAITS, bare)
	if more and not YourWords._has("\\b(?:next to|near|beside|behind|in front|by the|in the|on the|away|back|down|time|a try|a shot|a minute|a break|a rest)\\b", more.get_string(1)):
		return "make the %s with %s" % [it, more.get_string(1)]
	var plus := YourWords._has("^%s*(?:put |add )?((?:an?|some|two|three|lots of) [a-z][a-z' -]{1,30}? (?:on top|on it|in it|in front|on the side|next to it|around it|inside|at the top|behind it)(?: of it)?)$" % WAITS, bare)
	if plus:
		return "make the %s with %s" % [it, plus.get_string(1)]
	return ""


func _is_a_plain_look(how: String) -> bool:
	return YourWords._has("^(?:%s|%s)(?: |$)" % [LOOKS, "|".join(PackedStringArray(Reader.COLORS.keys()))], how) != null


func _lets_go_of(it: String) -> void:
	var forgets := _m.deeds.hears("forget the " + it)
	if not forgets.is_empty():
		_m.deeds.do(_m.deeds.weigh(forgets.what, forgets.about, forgets.how))


var _picked := ""               # what it thought of when you only said how it should be
var _picked_at := -1e6

func _in_other_words(said: String) -> String:
	if now.is_open() and YourWords._has("^(?:ha(?:ha)*|lol|ok|and|please|now|yes|no|wait|oh|hm+|cool|nice|,| )*(?:(?:tell me |do |say |give me |got |let's hear )?(?:another|one more|a different one|a new one|a better one|a second one)(?: one)?|again|more|next(?: one)?|encore)(?: please| then| now)*[.!? ]*$", said):
		for row: Array in [["joke", "tell me a joke"], ["secret", "tell me a secret"], ["sing", "sing me a song"], ["something weird", "tell me something weird"], ["learned", "tell me something weird"], ["another fact", "tell me something weird"]]: # "another one", after a joke
			if _m.smalltalk.last_kind.begins_with(row[0]):
				return row[1]
	var meanwhile := YourWords._has("^(.{6,}?),? (?:while (?:we|i|you)(?:'re| are)? (?:wait|waiting|work|working|build|building|do that|are at it|at it)(?: for .*)?|in the meantime|in the meanwhile|until then|till then)[.!? ]*$", said)
	if meanwhile and orders_in(meanwhile.get_string(1)).is_empty(): # "tell me a joke while we wait"
		return meanwhile.get_string(1)
	var again := _the_order_again(said)
	if again != "":
		return again
	if now.is_open() and _wants_place.is_empty() and YourWords._has("\\b(?:place|spot) in mind\\b|\\bwhere (?:do you|should|to)\\b", now.says) and not _m.refer.waited_for().is_empty():
		_wants_place = {"what": "the " + str(_m.refer.waited_for().about).trim_prefix("the "), "until": _f().age + 70.0 * maxf(_m.pace, 1.0)}
	if not _wants_place.is_empty() and YourWords._has("^(?:no+|nah|nope|um+|hm+|wait|please|just|[,. ])*not (?:there|here|over there|over here|that (?:spot|place)|near .*|by .*|next to .*)$", said.rstrip("?!., ")):
		return "?where"
	var part := YourWords._has("^(?:like |just |maybe |and |please |can you |could you |then |ok )*make (?:the|its|his|her) (tail|ears?|eyes?|nose|legs?|arms?|head|feet|paws?|wings?|mouth|teeth|hair|roof|door|windows?|handle|spout|trunk|neck|body|belly|face|horns?|stem|leaves|top|bottom) ((?:a bit |a little |much |way |more |less )*[a-z]{3,12})$", said.rstrip("?!., "))
	if part: # of the thing you two are talking about
		var whole := now.about if now.is_open() and now.about != "" and _m._world.items.any(func(i: Dictionary) -> bool: return i.has("recipe") and World.name_of(i) == now.about) else _last_named
		if whole != "":
			return "make the %s with %s %s" % [whole, part.get_string(2), part.get_string(1)]
	const AT := "next to|beside|near|close to|by|behind|in front of|on top of|between|left of|right of|against|around|in|inside|over|across|under|outside|along"
	var bare := said.rstrip("?!., ")
	var f := _f()
	# "make something that flies", "something cozy would be nice"
	var some := YourWords._has("^(?:.*\\b)?(?:make|build|draw|paint|create|sculpt|want|need|like|love|have) (?:me |us |for me )?((?:something|anything) .{3,50})$|^(?:.*\\b(?:but|so|and|maybe|well|idk) )?((?:something|anything) .{3,40}?) (?:would|could|might|will) (?:be|look) (?:nice|good|cool|great|fun|awesome|lovely|perfect|cute)(?: .{0,20})?$", bare)
	if some and _m.whose == "raccoon" and YourWords._has("\\b(?:build|make|create|design|construct)\\b", bare) and YourWords._has("\\b(?:big|huge|giant|enormous|massive|crazy|insane|epic|grand|impressive|biggest|craziest|coolest)\\b", some.get_string(1) + some.get_string(2)):
		some = null # he knows what that is
	if some and YourWords._has("\\b(?:not|don't|didn't|never|to (?:say|tell|ask|show)|wrong|else)\\b", some.get_string(1) + some.get_string(2)) == null and YourWords._has("^(?:do|did|does|have|are|is) (?!you think you c)", bare) == null:
		var how := Something.asked(some.get_string(1) + some.get_string(2))
		var color := YourWords._has("\\b%s\\b" % Something.COLOR, how)
		var plain := how if color == null else how.replace(color.get_string(), "").strip_edges()
		var fond: Array = f.subjects.keys().filter(func(n: String) -> bool: return Cards.can_make(n) or not ModelShelf.find(n).is_empty())
		var one := Something.like(plain, fond, _m._rng) if plain != "" else ""
		if one == "" and color:
			one = str(fond[_m._rng.randi() % fond.size()]) if not fond.is_empty() else Something.like("cute", [], _m._rng)
		if one != "" and Gate.kind_words(one):
			_picked = one
			_picked_at = f.age
			var verb := "draw" if YourWords._has("\\b(?:draw|paint)\\b", bare) else "make"
			return "%s %s%s" % [verb, "a %s " % color.get_string() if color else "", Cards.a(one) if color == null else one]
	# what the place itself would have to do: that's for the creator
	var sky := YourWords._has("^(?:hey |ok |please |can you |could you |can we |let's |i want you to |just )*((?:make it (?:rain|snow|night(?: ?time)?|day(?: ?time)?|dark(?:er)?(?: (?:in here|outside|here))?|sunny|foggy|storm(?:y)?|warmer|colder|windy|thunder|bright(?:er)? (?:in here|outside|here)|winter|summer|spring|autumn|halloween))|turn (?:off|on|down|up) (?:all )?the (?:lights?|sun|gravity|rain|snow)|turn the (?:lights?|sun|gravity|rain|snow) (?:off|on|down|up)|add (?:some )?(?:rain|snow|weather|fog|a day and night|gravity|multiplayer))(?: please| now)*$", bare)
	if sky:
		return "ask the creator to " + sky.get_string(1)
	# "go get him"
	if YourWords._has("^(?:hey |ok |please |can you |could you |then |and |well )*(?:go )?(?:and )?(?:get|fetch|call|find|bring) (?:him|%s|the %s)(?: here| over here| for me| please| over)*$" % [_m.refer.other_name(), _m.refer.other_name()], bare) or _m.whose == "raccoon" and YourWords._has("^(?:please |can you )*go (?:and )?(?:get|fetch|call|find) (?:it|her)$", bare) and now.about in ["cat", "the cat"]:
		return "tell the %s to come here" % _m.refer.other_name()
	# "and hang it in the library", said about a picture
	if not _m.refer.waited_for().is_empty():
		var hang := YourWords._has("^(?:and |then |please |maybe |you can |can you |could you )*(?:hang|stick|pin|mount) (?:it|that|this)(?: up)? ((?:in|on|over|next to|by|near|behind|above|at|here|there)\\b.{0,36})$", bare)
		if hang:
			return "put it " + hang.get_string(1).replace("above", "over")
		var as_me := YourWords._has("^(?:and |but |please |then )*make me (?:look )?([a-z][a-z' -]{2,24})$", bare)
		if as_me and str(_m.refer.waited_for().about).contains("portrait"):
			return "make it " + as_me.get_string(1)
	# "i want a pet", "a dragon"
	if _m.smalltalk.last_kind in ["get a pet", "want to build", "no idea what", "what to do", "did that already"]:
		var that := YourWords._has("^(?:um+ |hm+ |like |maybe |how about |what about |ok |then |i want |just )*(an? (?!bit|little|lot|joke|game|walk|break|hug|story|race|riddle|song)[a-z][a-z' -]{2,30})$", bare)
		if that and _thing_in(that.get_string(1)) != "":
			return "%s me %s" % ["build" if _m.whose == "raccoon" and YourWords._has("\\b(?:" + BUILDINGS + ")\\b", that.get_string(1)) else "make", that.get_string(1)]
	# "put something here", "it needs a door", "can we move it closer to the computer"
	if YourWords._has("^(?:hey |ok |so |and |please |maybe |we should |you should |you could |can you |could you |let's )*(?:put|place|make|build|add) (?:something|anything)(?: nice| cool| cute| new| pretty| else)? ((?:right |over )?(?:here|there)|in this (?:corner|spot|room|place)|on this spot)(?: please)?$", bare):
		var fond_of: Array = f.subjects.keys().filter(func(n: String) -> bool: return Cards.can_make(n) or not ModelShelf.find(n).is_empty())
		var one := Something.like("cute" if f.subjects.is_empty() else "nice", fond_of, _m._rng) if fond_of.is_empty() or _m._rng.randf() < 0.3 else str(fond_of[_m._rng.randi() % fond_of.size()])
		one = one if one != "" else Something.like("cozy", [], _m._rng)
		if one != "" and Gate.kind_words(one):
			_picked = one
			_picked_at = f.age
			return "make %s and put it %s" % [Cards.a(one), "over there" if bare.contains("there") else "here"]
	var needs := YourWords._has("^(?:i think |maybe |but |and |hm+ |honestly |ok )*(it|that|this|the [a-z ]{2,24}?|that [a-z ]{2,24}?) (?:needs|need|could use|is missing|should get|still needs|just needs|only needs|wants) ((?:an? |some |more |two |three |bigger |smaller |longer |another )[a-z' -]{2,30})(?: i think| though| maybe)?$", bare)
	if needs and not YourWords._has("\\b(?:time|help|love|break|nap|rest|hug|snack|name|friend|work|moment|minute|day|space|room|color|colors|look|lot)\\b", needs.get_string(2)):
		var to_it := _m.refer.now_it()
		if not needs.get_string(1) in ["it", "that", "this"]:
			return "make %s with %s" % [needs.get_string(1).replace("that ", "the "), needs.get_string(2)]
		if to_it != "" or not _m.refer.waited_for().is_empty():
			return "make it with " + needs.get_string(2)
		var seen := _m.refer.looked_at()
		if not seen.is_empty():
			return "make %s with %s" % [Referring.called(seen), needs.get_string(2)]
	var closer := YourWords._has("^(?:hey |ok |so |and |but |maybe )*(?:can|could|should|shall|let's|may) ?(?:we|you|i|us)?(?: maybe| please| just)? (?:move|put|carry|bring|push|place) (it|that|this|the [a-z ]{2,24}?) ((?:a bit |a little |much )?(?:closer to|further from|nearer to|away from|next to|near|by|beside|behind|in front of|into|inside|on top of|over to|to) (?:the |that |you|me|your |my )?.{0,30})(?: please| maybe)*$", bare)
	if closer:
		return "move %s %s" % [closer.get_string(1), RegEx.create_from_string("^(?:a bit |a little |much )?(?:closer to|nearer to|over to|to)(?= )").sub(closer.get_string(2), "next to")]
	# "i want to build something", "something big", "you choose"
	if YourWords._has("^(?:it |that )?(?:doesn't|does not|don't|needn't) (?:really |even )?have to be (?:an? |the )?[a-z ]{3,24}(?: though| tho)?$", bare):
		return "it can be something else"
	if _m.smalltalk.last_kind in ["want to build", "no idea what", "what to do", "did that already"] or _m.smalltalk.last_kind == "" and _m.smalltalk.kinds.slice(-2).any(func(k: String) -> bool: return k in ["want to build", "no idea what"]):
		var kind_of := YourWords._has("^(?:um+ |hm+ |like |maybe |idk |just |how about |what about |i want )*(?:something|anything) ([a-z' -]{3,30})$", bare)
		if kind_of and not kind_of.get_string(1) in ["else", "fun", "to do"] or YourWords._has("^(?:um+ |hm+ |idk |then |ok |just |no )*(?:you (?:choose|pick|decide|tell me)|surprise me|up to you|(?:it's |it is )?your choice|whatever(?: you (?:want|like))?|anything|dealer's choice|i don't care)$", bare):
			var them: Array = f.subjects.keys().filter(func(n: String) -> bool: return Cards.can_make(n) or not ModelShelf.find(n).is_empty())
			if _m.whose == "raccoon" and (kind_of == null or YourWords._has("\\b(?:big|huge|tall|giant|crazy|epic|high|large|cool|awesome)\\b", kind_of.get_string(1))):
				return "build me a %s" % ["tower", "bridge", "castle", "lighthouse", "temple", "windmill"][_m._rng.randi() % 6]
			var it := Something.like(Something.asked("something " + kind_of.get_string(1)) if kind_of else "cute", them, _m._rng)
			if it != "" and Gate.kind_words(it):
				_picked = it
				_picked_at = f.age
				return "make " + Cards.a(it)
	var where := YourWords._has("^(?:no+,? |wait,? |actually,? |sorry,? |hm+,? |um+,? |maybe,? |ok,? |just |how about |what about |put it |then |i think |i meant? |not there,? )*((?:right |just |over )?(?:%s) (?:the |that |this |your |my |me\\b|here\\b|there\\b).{0,40}?|(?:over |right )?(?:here|there))(?: maybe| please| i think| then| instead| would be (?:nice|good|cool))*$" % AT, bare)
	if where and not _wants_place.is_empty() and f.age < float(_wants_place.until):
		var what := str(_wants_place.what)
		if str(_m.refer.waited_for().get("about", "-")).trim_prefix("the ") == what.trim_prefix("the "): # it isn't there yet
			return "put it " + where.get_string(1)
		return "move %s %s" % [what, where.get_string(1)]
	if YourWords._has("^(?:hey |ok |so |and |but |hm+ |well |maybe )*(?:can|could|should|shall|may|let's|let us|would you|will you|can't)(?: we| i| you| it)?(?: please| maybe| just)? (?:move|put|carry|bring|place|have) (it|that|this|that one|the [a-z ]{2,24}?) (?:to )?(?:somewhere|some place|someplace|anywhere|to a|in a|a) ?(?:nicer|better|else|different|more visible|nice|good|special|prettier|quieter|sunnier)?(?: place| spot)?(?: maybe| please)*$", bare):
		var it := _m.refer.now_it()
		var named := YourWords._has("\\b(?:move|put|carry|bring|place|have) (the [a-z ]{2,24}?) (?:to |somewhere|some place|someplace|anywhere|in a|a )", bare)
		if named or it != "":
			_wants_place = {"what": named.get_string(1) if named else it, "until": f.age + 70.0 * maxf(_m.pace, 1.0)}
			return "?where"
	_wants_place = {} if f.age > float(_wants_place.get("until", 0.0)) else _wants_place
	if where and not _before.is_empty() and f.age - float(_before.at) < 60.0 * maxf(_m.pace, 1.0) and YourWords._has("^(?:no|wait|actually|sorry|not there|hm|maybe|i mean)", bare):
		var was := RegEx.create_from_string("\\b(?:right |just |over )?(?:%s) (?:the |that |this |your |my |me\\b|here\\b|there\\b).*$|\\b(?:over |right )?(?:here|there)$" % AT).sub(str(_before.said), where.get_string(1))
		if was != str(_before.said):
			return was
		if YourWords._has("\\b(?:put|move|place|build|make|want)\\b", str(_before.said)):
			return "put it " + where.get_string(1)
	if now.is_open() and (_m.refer.waited_for().get("about", "") != ""):
		if where: # "build a bridge." "over the river."
			return "put it " + where.get_string(1)
		var has := YourWords._has("^(?:so |and |oh |ok |cool |but )*(?:is it (?:going to|gonna)|will it|does it|can it|could it|should it|would it)(?: also| even)? (?:have|get|come with) ((?:an? |some |any |lots of |many )?[a-z][a-z' -]{2,30})$", bare)
		if has:
			return "make the %s with " % str(_m.refer.waited_for().about).trim_prefix("the ") + has.get_string(1).replace("any ", "")
	return ""


var _before := {}               # what you said about some thing a moment ago

## "No, the lighthouse, not the teapot": the same again, but about the lighthouse. "" if it's nothing like that.
func _corrected(said: String) -> String:
	if _before.is_empty() or _f().age - float(_before.at) > 60.0 * maxf(_m.pace, 1.0):
		return ""
	var bare := said.rstrip("?!., ")
	var hit := YourWords._has("^(?:no+|nope|not that(?: one)?|wrong(?: one)?|sorry|oops|wait|i meant?|i was talking about)\\b[,. ]*(?:(?:no|not that one|sorry|i meant?|i was talking about|the other one)[,. ]+)*(?:the |that |your |my )([a-z][a-z' -]{1,30}?)(?:[, ]+(?:and )?not (?:the |that |your )[a-z' -]+)?$|^not (?:the |that |your )[a-z' -]+?,? (?:but )?(?:the |that |your )([a-z][a-z' -]{1,30})$", bare)
	if hit == null:
		return ""
	var x := "the " + (hit.get_string(1) + hit.get_string(2)).strip_edges()
	var it := _m.refer.pick(x, [], true)
	if it.items.is_empty() or not it.named and it.score < 0.7:
		return ""
	_m.refer.last = int(it.items[0].get("id", -1))
	var was := str(_before.said)
	var out := RegEx.create_from_string("\\b(?:the|that|this|your) (?:[a-z]+ ){0,2}?(?:%s|thing|one)\\b" % Deeds._safe(_last_named)).sub(was, x) if _last_named != "" else was
	if out == was:
		out = RegEx.create_from_string("\\b(?:it|that|this)\\b").sub(was, x)
	return out if out != was else x

## ":(", "<3", "*hugs you*": what people type when they mean a face or do something with their hands.
const SIGNS := {":(": "i am sad", ":'(": "i am so sad", ":c": "i am sad", "=(": "i am sad", ":[": "i am sad", ";(": "i am sad", "</3": "my heart is broken", "<3": "i love you", "<33": "i love you", "<333": "i love you", ":*": "kiss", ":)": "i am smiling at you", ":-)": "i am smiling at you", "=)": "i am smiling at you", ":]": "i am smiling at you", ":3": "i am smiling at you", "^^": "i am smiling at you", "^_^": "i am smiling at you", "uwu": "i am smiling at you", "owo": "i am smiling at you",
	":d": "haha", "xd": "haha", "=d": "haha", ":p": "nyeh", ";p": "nyeh", ";)": "wink", ";-)": "wink", ":o": "wow", ":0": "wow", "o_o": "wow", "!": "wow", "!!": "wow", "!!!": "wow", ":/": "meh", ":|": "meh", "-_-": "sigh", "._.": "sigh", ">:(": "i am angry", "y": "yes", "n": "no", "ye": "yes", "nn": "no", "o": "oh", "o7": "yes sir"}
const ACTED := [["^(?:gently |softly |slowly |quickly )*(?:pets?|pats?|strokes?|scratch(?:es)?|rubs?)\\b", "let me pet you"], ["\\b(?:hugs?|cuddles?|snuggles?|squeezes?)\\b", "hugs"], ["\\bboops?\\b", "boop your nose"], ["\\b(?:kiss(?:es)?)\\b", "kiss"], ["\\bhigh ?fives?\\b", "high five"], ["\\bfist ?bumps?\\b", "fist bump"],
	["^(?:sits?|lies?|lays?|flops?)\\b", "i will sit with you"], ["^(?:waves?|nods hello)\\b", "hello"], ["^(?:laughs?|giggles?|chuckles?|snorts?|wheezes?)\\b", "haha"], ["^(?:cr(?:y|ies)|sobs?|sniff(?:s|les)?)\\b", "i am so sad"], ["^(?:sighs?)\\b", "sigh"], ["^(?:yawns?)\\b", "yawn"], ["^(?:shrugs?)\\b", "i do not know"], ["^(?:nods?)\\b", "yes"],
	["^(?:shakes (?:my |his |her |their )?head)\\b", "no"], ["^(?:smiles?|grins?|beams?)\\b", "i am smiling at you"], ["^(?:winks?)\\b", "wink"], ["^(?:bows?|curtsies?)\\b", "bow"], ["^(?:dances?|twirls?)\\b", "let's dance"], ["^(?:sings?|hums?)\\b", "sing with me"], ["^(?:runs? away|leaves?|walks away)\\b", "bye"], ["^(?:faints?|dies|falls over|collapses?)\\b", "i am dead"], ["^(?:gasps?)\\b", "wow"]]

## [what you mean], or [an answer, its tone].
func _acted_out(text: String) -> Array:
	var bare := text.strip_edges().to_lower()
	if SIGNS.has(bare):
		return [SIGNS[bare]]
	var hit := YourWords._has("^\\*+ ?([a-z][a-z' ,-]{1,60}?)[.!]? ?\\*+$|^-([a-z][a-z' ,-]{1,60})-$", bare)
	if hit == null:
		var ends := YourWords._has("^(.{3,}?) ?(?:<3+|:\\)|:-\\)|:d|\\^\\^|:3|;\\)|:p|:\\()$", bare) # "you're cute <3"
		return [text.strip_edges().left(ends.get_string(1).length())] if ends else [text]
	var does := hit.get_string(1) + hit.get_string(2)
	var cat := _m.whose == "cat"
	var gives := YourWords._has("^(?:gives?|hands?|offers?|feeds?|brings?|passes|shares?|puts down) (?:you |the cat |the raccoon |it |him |her |them )?(an? |some |the |my |your )?([a-z][a-z' -]{1,24}?)(?: (?:to|with) (?:you|the cat|the raccoon|it|him))?$", does)
	if gives and not YourWords.is_rude(gives.get_string(2)):
		var x := ("" if gives.get_string(1) == "my " else gives.get_string(1)) + gives.get_string(2)
		var sweet := YourWords._has("\\b(?:hug|kiss|pat|high five|cuddle)s?\\b", x)
		if sweet:
			return ["hugs"]
		return [("%s? for me? i hold it very carefully. ... now i smell it.|oh. %s. thank you. i keep half for later. ... there's no half left.|for me? %s. nobody ever gave me %s before." if cat else "%s! gone. what %s? i never saw it.|ooh, %s. half for me, half for later-me.|%s? i accept. i was born for this.").replace("%s", x), "happy"]
	var throws := YourWords._has("^(?:throws?|tosses|kicks?|rolls?|launch(?:es)?) (?:you )?(?:an? |the |my |some )?([a-z][a-z' -]{1,20}?)(?: (?:to|at|for|towards?|over to) .*)?$", does)
	if throws and not YourWords.is_rude(throws.get_string(1)):
		return [("i look where it goes. ... it goes far. do i have to?|got it. in my head. it's a very good %s.|i ran two steps. then i saw something nicer. sorry, %s." if cat else "mine! mine mine mine. ... got it. again!|and the crowd goes wild! he's got the %s!|i caught it with my face. that counts.").replace("%s", throws.get_string(1)), "happy"]
	for row: Array in ACTED:
		if YourWords._has(row[0], does):
			return [row[1]]
	return ["i saw that. you did it very nicely.|mhm. then i do it, too. ... did you see?|okay. i pretend with you. what happens next?" if cat else "ha! nice moves. my turn. ... that was it. you missed it.|and then? don't stop, i'm invested.|okay, we're doing this. i put on a tiny hat.", "happy"]



var _last_named := ""           # the thing the sentence before was about


func hear(text: String, the_rest := false) -> void:
	var f := _f()
	if not the_rest:
		_m.nerves.you_said(text)
		lines.append(["you", text])
		lines = lines.slice(-14)
	_also = ""
	var acted := _acted_out(text)
	if acted.size() > 1:
		f.feel("we pretended something", {"joy": 0.08, "company": 0.08}, "")
		_later(f.pick(acted[0]), acted[1], "nothing", "", 0.5, {"kind": "talk"})
		return
	var right := as_meant(acted[0])
	var said := right.to_lower().replace("’", "'").strip_edges()
	var first := YourWords._has("^(?:(?:oh|ooh|ah|cool|nice|great|awesome|sweet|neat|wow|whoa|ok|okay|alright|all right|sure|haha\\w*|lol|lmao|lmfao|rofl|hehe\\w*|xd|good|perfect|interesting|hm+|well|so|um+|uh+|anyway|btw|by the way|lowkey|highkey|ngl|tbh|yo|bruh|bro|dude)[,!. ]+)+(?=(?:can|could|will|would|what|what's|where|where's|who|who's|why|how|how's|when|which|make|build|put|move|show|let me|let's|do you|does|did|is|are|i want|give|bring|take|name|call)\\b)", said)
	if first and said.length() - first.get_string().length() > 5: # "cool, can i see it?"
		right = right.substr(first.get_string().length()) if right.to_lower().replace("’", "'").begins_with(first.get_string()) else right
		said = said.substr(first.get_string().length())
	var trail := YourWords._has("[ ,.!]+(?:lol|lmao|haha\\w*|hehe\\w*|xd|rofl|pls|plz|bro|dude|man|:\\)|:d|tho|though|ngl|tbh|rn|fr|no cap|btw|idk|or whatever|or smth|or something like that|if you (?:can|want|like)|if that's ok(?:ay)?)[ .!?]*$", said)
	var dared := YourWords._has("^i (?:double |triple )?dare (?:you|ya) to (.{2,60})$", said)
	if dared: # "i dare you to spin"
		right = dared.get_string(1)
		said = right
	if trail and said.length() - trail.get_string().length() > 5: # "then make one lol"
		var ends := said.strip_edges().right(1) if said.strip_edges().right(1) in ["?", "!"] else ""
		said = said.left(trail.get_start()) + ends
		right = right.left(trail.get_start()) + ends if right.length() >= trail.get_start() else said
	if _m.doing == "sleep":
		if understand(right).kind != "wake":
			return
		_m._wake_up()
	if _m.senses.ready_for("you talked to it", 45.0):
		f.feel("you talked to it", {"company": 0.14, "you.curiosity": 0.05, "you.warmth": 0.015}, "")
	if now.is_open() and YourWords._has("\\bwhat (?:do|should|shall|can|are) (?:we|i)(?: going to)? (?:build|make)\\b|\\bsay what (?:we|i) (?:build|make)\\b", now.says):
		var what := YourWords._has("^(?:maybe |how about |what about |let's (?:do|make|build|try) |i want |i'd like |um |uh |hm+ |we could (?:do|make|build) |make |build )*((?:an? |the |some )?[a-z][a-z' -]{2,36})$", said.rstrip("?!., "))
		if what and what.get_string(1).split(" ").size() < 6 and Takes.sort_of(_thing_in(what.get_string(1))) != "":
			right = "%s %s" % ["build" if _m.whose == "raccoon" else "make", what.get_string(1)]
			said = right
	_m.stays_with_you(45.0 if _m.telling.is_on() else 26.0)
	var name_it := _m.refer.the_name(said)
	var instead := _corrected(said)
	if _m.tales.hears(said):
		return
	if _names_me(said):
		return
	var played := _m.games.hears(said) if f.you.hurt < 0.8 else []
	if played.size() > 2: # "simon says hop"
		f.feel("we played a game with words", {"joy": 0.06, "company": 0.08}, "")
		if played.size() > 3 and _m.smalltalk.does(played[2]):
			_later(f.pick(played[3]), "happy", played[2], "", 0.5, {"kind": "talk"})
			return
		hear(played[2], true)
		return
	if not played.is_empty():
		f.feel("we played a game with words", {"joy": 0.06, "company": 0.08}, "")
		_later(f.pick(played[0]), played[1], "nothing", "", 0.5, {"kind": "talk"})
		return
	var two := _two_in(said) if not the_rest and _m.doing != "sleep" and f.you.hurt < 0.8 else []
	if not two.is_empty(): # one after the other
		hear(two[0], true)
		_also = two[1]
		return
	var mended := YourWords._has("^(?:no+,? |hey,? |wait,? |sorry,? )*i (?:said|meant|mean|was saying) (?:an? |the )?([a-z' -]{2,20}?),? not (?:an? |the )?([a-z' -]{2,20})$", said.rstrip("?!., "))
	if mended: # "no, I said boat, not goat"
		var was := str(_before.get("said", "")) if f.age - float(_before.get("at", -1e6)) < 60.0 * maxf(_m.pace, 1.0) else ""
		if was.contains(mended.get_string(2)):
			if not _m.refer.waited_for().is_empty():
				_lets_go_of(str(_m.refer.waited_for().about).trim_prefix("the "))
			hear(was.replace(mended.get_string(2), mended.get_string(1)), true)
			return
		_later(f.pick(_m.smalltalk.by_form(said)[0]), "happy", "nothing", "", 0.6, {"kind": "talk"})
		return
	if YourWords._has("\\b(?:lol|lmao|haha\\w*|hehe\\w*|xd|rofl|jk|😂)", text.to_lower()) and (understand(right).kind == "mean" or YourWords._has("\\byou(?:'re| are) (?:the worst|such an? [a-z]+|terrible|impossible|awful|crazy|insane|an idiot|a dork|a goof)\\b|\\bi hate you\\b", said)):
		var tease := _m.smalltalk.by_kind("teasing") # said with a laugh, so it isn't mean
		_later(f.pick(tease.cat if _m.whose == "cat" else tease.raccoon), "happy", "nothing", "", 0.6, {"kind": "talk"})
		f.feel("you teased it", {"joy": 0.06, "company": 0.06, "you.warmth": 0.01}, "")
		return
	var meets := _m.remarks.hears(said)
	if meets == "?":
		return
	elif meets != "":
		hear(meets)
		return
	if _counts(said) or _asks_for_something(said) or _for_somebody(said) or _pictures_us(said):
		return
	_m.idea_web.hears(said)
	if f.you.hurt < 0.8 and (_m.curious.hears(said) or _m.nerves.hears(said)):
		return
	_times = 1
	var many := YourWords._has("^((?:hey |ok |so |please |now |and |can you |could you |will you |would you |i want you to |maybe )*(?:make|draw|paint|sculpt|create)(?: me| us)?) (two|three|four|five|six|a couple(?: of)?|a few|several|2|3|4|5|6) (?!of\\b|things\\b|more\\b)([a-z' -]{2,26}?)( please| now)*$", said.rstrip("?!., "))
	if many:
		var single := Pastime.one_of(many.get_string(3))
		if single != many.get_string(3) and YourWords._has(BUILT, single) == null:
			_times = _number(many.get_string(2))
			said = "%s %s" % [many.get_string(1), Cards.a(single)]
			right = said
	var go := _m.telling.as_order(said)
	if go == "":
		go = _the_wish(said)
	if go == "":
		go = _ideas_of_yours(said)
		if go == "?":
			return
	if go == "":
		go = _in_other_words(said)
	if go == "?where":
		_later(f.pick("yes. where do you see it?|yes. by the window, by the door, or next to something?" if _m.whose == "cat" else "sure. where to? point or say.|i was thinking that, too. where do you want it?"), "idea", "nothing", "", 0.6, {"kind": "talk"}, "own")
		return
	if go != "":
		right = go
		said = go
	elif name_it != "":
		right = "call it " + name_it
		said = right
	elif instead != "":
		right = instead
		said = instead
	var at_last := YourWords._has("^(.*[a-z)][.!;] +)(?:(?:so|and|but|anyway|hey)[, ]+)*((?:what|who|how|where|when|why|which|can|could|do|did|does|are|is|will|would|should|have|am|don't|aren't)(?:'s|'re)? [^.!?;]*\\b(?:you|your)\\b[^.!?;]*\\?*)$", said)
	if at_last and go == "" and instead == "" and name_it == "" and at_last.get_string(2).split(" ", false).size() > 2 and orders_in(at_last.get_string(1)).is_empty() and Gist.is_sad(at_last.get_string(1)) == false: # "i have too many kittens. do you want one?"
		said = at_last.get_string(2)
		right = said
	if YourWords._has("^(?:(?:so|but|and|ok|okay|well)[, ]+)*(?:then|so)[, ]+(?:what|why|who|how|where|when|which|do|does|did|is|are|can|could|will|would|have|has|should)(?:'s|n't)? [a-z']+ [a-z]", said) and go == "" and instead == "" and name_it == "": # "then why are you watching tv?"
		said = RegEx.create_from_string("^(?:(?:so|but|and|ok|okay|well)[, ]+)*(?:then|so)[, ]+").sub(said, "")
		right = said
	var after_well := YourWords._has("^(?:(?:well|oh|ah|hey|hi|hello|boy|man|dude|hmm*|um+|uh+|i mean|you know|actually|ok(?:ay)? so|so um|(?:see|look|listen)(?=[,.!])|honestly|anyway|yeah well)[,. ]+)+(?!done\\b|well\\b|then\\b)(\\S+ \\S+ \\S+.*)$", said) if go == "" and instead == "" and name_it == "" else null
	if after_well and _m.smalltalk.hears(said, {}).get("score", 0.0) < 0.97: # "well, that's between two and four"
		said = after_well.get_string(1)
		right = right.right(said.length()) if right.to_lower().ends_with(said) else said
	var nicely := YourWords._has("^(?:please,? )?(\\S+ \\S+ \\S+.*?),? please[!?. ]*$", said)
	if nicely == null:
		nicely = YourWords._has("^please,? (\\S+ \\S+ .*)$", said)
	if nicely and go == "" and instead == "": # what you ask for counts, not the "please"
		said = nicely.get_string(1)
		right = said
	var opens := YourWords._has(FIRST_OF_ALL + "(\\S+ \\S+ \\S+.*)$", said)
	if opens and instead == "" and go == "" and _m.deeds.open.is_empty() and _m.showing.asks == "" and _m.refer.open.is_empty(): # "sure. do you have an id?" is about the id
		said = opens.get_string(1)
		right = said
	var after_no := YourWords._has("^(?:no+|nah|nope|yes|yeah|ok|okay)[,. ]+(?!not\\b|more\\b|one\\b|way\\b|idea|problem|thank|need|worries|doubt|longer|matter|clue|i (?:don't|do not|didn't|mean)\\b)(\\S+ \\S+ .+)$", said)
	if after_no and instead == "" and go == "" and _m.deeds.open.is_empty() and _m.showing.asks == "" and _m.refer.open.is_empty(): # "no, it's actually really nice" is about how nice it is
		var rest := after_no.get_string(1)
		if rest.split(" ", false).size() >= (3 if not YourWords._has("^(?:i|it|he|she|they|we|you|that|there|this)(?:'s|'re|'m)? (?:really |already |just )*(?:do|does|did|am|is|are|was|were|have|has|will|would|can|could|don't|didn't|doesn't|isn't|haven't|it|that)\\b(?: (?:too|also|now|it|that|not|really|already))*$", rest.rstrip("?!., ")) else 9) or _m.smalltalk.hears(rest, _m.refer.names()).get("score", 0.0) >= 0.8 or not understand(rest).kind in ["", "topic", "doing", "no", "yes"] or not _m.refer.asks(rest).is_empty():
			said = rest
			right = rest
	if YourWords._has("\\b(?:it|that|this|the|make|build|draw|put|move|turn|paint|call)\\b", said):
		_before = {"said": said, "at": f.age}
	var alone := understand(right)
	var meant := now.belongs(right, alone)
	if meant.kind == "why" and not YourWords._has("^(?:but |and |oh |so |no,? |ok(?:ay)?,? |wait )*(?!(?:why|how come) (?:did|do|does|is|are|was|were|would|will|can) (?:she|they|people|everyone|the|my|some)\\b)(?:why|how come|what for)(?:'s| not| did| do| does| are| is| was| were| would| would)*(?: (?:you|u|that|this|it|he|she|they|so|is|are|was|feel|feeling|like|sad|happy|mad|angry|upset|scared|excited|smiling|quiet|grumpy|do|doing|did|does|say|said|saying|think|thinking|want|to|the|a|really|just|tho|though|right|now|then|exactly|matter|what|wanted|there|here|made|make|build|built|one|big|blue|red|small|today|all))*[?!. ]*$", said):
		meant = alone if alone.kind != "wonders" or alone.about != "" else {"kind": "", "about": ""} # it asks about something else than what it just did
	_m.looks_at_you = 6.0
	var heard := _m._with_you.heard
	meant.said = said
	var search := search_in(text.to_lower().replace("’", "'").strip_edges())
	meant.ones = []
	_m.telling.mind_the_words(said)
	var sure := _m.smalltalk.hears(said, {})
	var still_that := not _m.refer.waited_for().is_empty() and said.split(" ", false).size() < 9 and YourWords._has("^(?:and |but |also |then |ok |no |maybe |actually |just )*(?:(?:way |much |a (?:bit|little) |even )?(?:bigger|smaller|taller|wider|longer|shorter|rounder)\\b|(?:put|place|make|paint|colou?r|move|turn) (?:it|this|that|them|one)\\b|with (?:an? |some |two |lots of )|without )", said) != null # it goes on with your order
	var told := _m.telling.hears(said, meant) if not still_that and search.is_empty() and not (sure.get("firm", false) and sure.score >= 0.97 and not sure.kind in Telling.INSTEAD) and (not meant.kind in ["in need", "name", "sorry", "mean"] or meant.kind == "sorry" and _m.telling.is_on() and YourWords._has("\\b(?:say|said|saying|says|told|tell|write|call|text)\\b", said)) and not (_m.deeds.open.size() > 0 and meant.kind in ["yes", "no", "no idea", "please", "change"]) and f.you.hurt < 0.7 else {}
	if not told.is_empty():
		meant.saying = told
		meant.kind = "talk" if meant.kind != "private" else "private"
		meant.about = str(told.get("about", "")) if meant.kind == "talk" and meant.about != "" else ""
	else:
		meant.ones = _what_you_want(said, meant, search)
	if told.is_empty() and meant.ones.is_empty() and not meant.has("shown"):
		_listen(said, meant, alone)
		if meant.kind in ["talk", "", "topic", "glad", "down", "tired", "private", "i like", "dislike", "bye"] and not meant.has("shown") and not meant.get("saying", {}).get("firm", false):
			_m.telling.opens(said)
	heard.hear(right, meant)
	meant.text = text
	meant.since = heard.talked(meant.about, meant.kind) if meant.kind in TOPICS else ""
	if _m.refer.last >= 0 and meant.kind in ["thing", "order", "change", "like", "what is", "topic", "why"]:
		var that := _m._world.by_id(_m.refer.last)
		_last_named = World.name_of(that) if not that.is_empty() else ""
	_it_matters(meant)
	meant.will = now.takes_in(meant) if meant.ones.is_empty() else ""
	_find_words(text, meant)


var _also := ""                # what else you asked in the same breath
var _also_in := 0.0


## "What's your name and how old are you?" -> both, if it can answer each of them. [] if that's one thought.
func _two_in(said: String) -> Array:
	if said.length() < 14 or said.length() > 160 or _m.telling.is_on() or not _m.deeds.open.is_empty() or _m.showing.asks != "" or not _m.refer.open.is_empty():
		return []
	const ASKS := "(?:(?:what|who|how|where|when|why|which)(?:'s|'re)?|(?:can|could|do|did|does|are|is|will|would|should|have|am|don't|aren't) (?:you|we|i|he|she|it|they|there|the|your|that|this|cats|raccoons))\\b"
	for hit in RegEx.create_from_string("(?:[?!.]+ *(?:and |also |but |so |oh |then |plus )*|,? (?:and|also|plus)(?: also)? |, )(?=%s)" % ASKS).search_all(said):
		var a := said.left(hit.get_start()).strip_edges()
		var b := said.substr(hit.get_end()).strip_edges()
		if a.length() < 5 or b.length() < 5 or not orders_in(a).is_empty() or not orders_in(b).is_empty():
			continue
		var one := _m.smalltalk.hears(a, _m.refer.names())
		var other := _m.smalltalk.hears(b, _m.refer.names())
		if one.get("score", 0.0) >= 0.88 and other.get("score", 0.0) >= 0.8 and not one.kind in ["agree", "exclaim", "whatever", "maybe", "sigh", "what", "disagree", "silence", "question mark"]:
			return [a + "?" if YourWords._has("^" + ASKS, a) else a, b if one.kind != other.kind and not (one.kind == "other whereabouts" and other.kind == "other where") else ""]
	return []


## Everything you want it to do in this, weighed. Changes meant if the whole sentence is about something else than it seemed.
func _what_you_want(said: String, meant: Dictionary, search := {}) -> Array:
	if meant.kind in ["private", "name", "mean", "sorry", "in need"] or _f().you.hurt > 0.9:
		return []
	var answer := _m.deeds.answers(said, meant.kind) # it had asked you something
	if not answer.is_empty():
		meant.kind = "order"
		meant.about = answer.get("name", answer.about)
		return [answer]
	if _m.showing.asks != "" and now.is_open():
		var about_it := _m.showing.hears(said, meant.kind)
		if not about_it.is_empty():
			meant.kind = "shown"
			meant.about = about_it.about
			meant.shown = about_it
			return []
	var ones := []
	var firm := _m.smalltalk.hears(said, {}) if search.is_empty() else {}
	if firm.get("kind", "") == "cancel nothing" and not _m.deeds.hears(said).is_empty(): # there is something to cancel
		firm = {}
	if firm.get("firm", false) and firm.score >= 0.97: # "stay with me" isn't about standing still
		if meant.kind in PLAIN or meant.kind == "build":
			meant.kind = ""
			meant.about = ""
		return []
	if not search.is_empty(): # typed the way you typed it
		ones = [search]
	elif _it_is_about_one(said, meant):
		return []
	elif Deeds._hit(TIDIES, said):
		meant.saying = _m.smalltalk.by_kind("clean up")
		meant.kind = "talk"
		return []
	elif meant.kind in PLAIN and meant.about != "" and now.is_open() and Exchange._is(Exchange.ONES, said) and _m.deeds.hears(said).is_empty(): # "can you make one?"
		ones = [{"what": meant.kind, "about": meant.about, "how": "", "plain": true}]
	elif not meant.kind in ["change", "explains"]:
		ones = orders_in(said)
	elif meant.kind == "change" and _m.refer.now_it() != "" and (_m.deeds.latest.get("what", "") == "build" or Deeds._hit("\\b(?:one|another|new)\\b", said) == null) and not _m.refer.pick(said, [], false).named:
		ones = [{"what": "change", "about": _m.refer.now_it(), "how": said}]
	elif meant.kind == "change": # "make spike blue": not the last thing, but that one
		ones = orders_in(said).filter(func(o: Dictionary) -> bool: return o.what in ["move", "turn", "name", "apart", "bring"] or o.what == "change" and (_m.refer.pick(said, [], false).named or not _m.refer.building_in(said).is_empty() or o.has("part") or meant.has("how")))
		if ones.is_empty():
			return []
	if ones.size() == 1 and ones[0].get("plain", false) and ones[0].what != "build" and not (ones[0].what in ["make", "draw"] and Kinds.is_a_thing(ones[0].about)) \
			and _m.smalltalk.hears(said, {}).get("score", 0.0) >= 0.97: # "good night" is no order to sleep
		ones = []
	if ones.is_empty():
		if meant.kind in ["make", "build", "play", "sleep", "look up", "come"]: # it only sounded like one
			meant.kind = "topic" if meant.about != "" else ""
		return []
	var out := []
	for one: Dictionary in ones:
		var w := _m.deeds.weigh(one.what, one.about, one.how)
		if one.has("building"):
			w.merge({"building": one.building, "about": one.about, "words": one.how}, true)
		if one.has("typed"):
			w.merge({"typed": one.typed, "then": one.then})
		out.append(w)
	if out.size() == 1 and not out[0].ok and out[0].what in ["change", "apart"] and out[0].get("ask", "") == "" and not _m.refer.pick(said, [], false).named \
			and not YourWords._has("^(?:(?:please|can you|could you|will you|would you|now|then|and|also|ok|hey|just|i want you to|let's|cat|raccoon)[, ]+)*(?:make|change|paint|colou?r|turn|give|take|tear|destroy|remove|delete|get rid|knock|break|demolish|add|put|trash|throw|smash|burn|blow|crush|toss)\\b", said): # "that's just the altitude change, i think"
		return []
	if ones[0].has("typed"):
		meant.kind = "order"
		meant.about = out[0].about if Gate.kind_words(ones[0].typed) else ""
		meant.quiet = true
	elif out.size() == 1 and ones[0].get("plain", false) and (out[0].ok or ones[0].what == "build"):
		meant.kind = ones[0].what
		meant.about = ones[0].about
		if ones[0].what == "build":
			meant.merge({"building": ones[0].building, "words": ones[0].how}, true)
	else:
		meant.kind = "order"
		meant.about = out[0].get("name", out[0].about)
	return out


## "Search for ...", "build something based off of this search: ...". Those words are typed just like that. If it should make
## something of it, that comes after.
func search_in(said: String) -> Dictionary:
	const MAKES := "build|make|create|sculpt|draw|paint"
	var asked := ""
	var then := ""
	var based := Deeds._hit("\\b(" + MAKES + ")\\b.*?\\bbase[ds]?\\b.{0,24}?\\b(?:search(?:es)?|google|googling|searching)\\b(?: results?)?(?: for| of|:|,|-)* *(.+)$", said)
	if based:
		asked = based.get_string(2)
		then = based.get_string(1)
	else:
		var plain := Deeds._hit(Deeds.POLITE + "(?:go (?:and )?)?(?:search|google)(?: up)?(?: (?:on |in )?(?:the )?(?:web|internet|net|google|brave|online|browser|computer)\\b)?(?: for)?:? +(.+)$", said)
		if plain == null:
			return {}
		asked = plain.get_string(1)
		var more := Deeds._hit("^(.+?),?(?: and| then)+ (?:then )?(" + MAKES + ")\\b.*\\b(?:it|that|this|them|one|something|you find|you found)\\b.*$", asked)
		if more:
			asked = more.get_string(1)
			then = more.get_string(2)
	asked = asked.strip_edges().trim_prefix("\"").trim_suffix("\"").rstrip("?!., ").strip_edges()
	if asked.length() < 2 or asked in ["it", "that", "this", "something", "anything", "stuff", "things"]:
		return {}
	var about := _thing_in(asked) if Gate.kind_words(asked) and not YourWords.is_rude(asked) else ""
	return {"what": "look up", "about": about if about != "" else Gate.cut(asked, 60), "how": "", "typed": asked.left(120), "then": {"draw": "draw", "paint": "draw", "": ""}.get(then, "make")}


## The orders in what you said, one after the other: {"what", "about", "how"}.
func orders_in(said: String) -> Array:
	var search := search_in(said)
	if not search.is_empty():
		return [search]
	var out := []
	var told := ""
	var row := YourWords._has("^((?:[a-z,']+ ){0,5}?(?:make|draw|build|paint|sculpt|create)(?: me| us)?) ((?:an?|some) (?:(?!with|that|which|for|to|on|in|of|and)[a-z'-]+ ?){1,4}(?:(?:,? and |, )(?:an?|some) (?:(?!with|that|which|for|to|on|in|of|and)[a-z'-]+ ?){1,4}){1,4})[.!?]*$", said)
	if row: # "make a frog, a snail and a boat"
		var each := RegEx.create_from_string(",? and (?=an? |some )|, ").sub(row.get_string(2), "\n", true).split("\n", false)
		said = ". ".join(Array(each).map(func(x: String) -> String: return "%s %s" % [row.get_string(1), x.strip_edges()]))
	var parts := Deeds.clauses(said)
	_m.refer.breath({})
	if Deeds._hit("^(?:(?:but|and|so|hey|oh|well) )*(?:should i\\b|if (?:you|i|we) (?:could|had|were|was)\\b)", said): # it's asked what it thinks
		return out
	if Deeds._hit("^(?:(?:but|and|so|then|ok|well)[, ]+)*you can (?!make|build|draw|paint|put|take|bring|move|go|come|stop|call|name|delete|remove|start|do it|have)\\b", said):
		return out
	if Deeds._hit("^(?:(?:but|and|so|because|well|then|maybe|perhaps|hopefully|i think|i guess|i heard|apparently)[, ]+)*(?:(?:he|she|they|we|people|everyone|everybody|somebody|someone|nobody|my [a-z]+(?: [a-z]+)?|(?:it|that) (?:would|might) be [a-z]+ if)\\b)(?!'?s? ?(?:should|could|can|needs?|has to|have to|must|ought|want|gotta|really (?:should|need)))", said) and not _m.refer.pick(said, [], false).named: # somebody else does that, somewhere else
		return out
	for i in parts.size():
		var c: String = parts[i]
		if i > 0: # "i don't like the tree, get rid of it"
			_m.refer.breathe(parts[i - 1])
		if i == 0 and parts.size() > 1 and YourWords._has("^(?:(?:oh|just|ok|no|yes|hey|please|sorry|thank you|ha)[,.! ]+)*(?:wait|look|hold on|look at that|hang on|stay)[.,! ]*$", c): # "wait, do i need my passport?"
			continue
		if YourWords._has("\\bturn (?:left|right) (?:at|on|onto|into|after|before)\\b|\\bgo straight\\b|\\b(?:i|we)(?:'ll| will|'d| would| can| could) (?:just |then |also |rather )*(?:tell|look|take|make|bring|move|put|give|remove|delete)\\b|^(?:just )?(?:call|ask) (?:if|when|me|us|before|for)\\b", c) and not YourWords._has("\\byou\\b", c):
			continue
		var one := _m.deeds.hears(c)
		if one.is_empty() and Exchange._is(NO_ORDER, c):
			told = c # "i told you to build a tower. i want to change it"
			continue
		if one.get("what", "") == "name" and YourWords._has("^(?:an? (?!bob)|if |when |even |officially |quits|a day|in\\b|off\\b|out\\b|for\\b|back\\b|under\\b|it\\b|changes$)", str(one.how)):
			continue
		if one.get("what", "") in ["bring", "lead"]:
			one.about = RegEx.create_from_string(" (?:first|now|please|then|real quick|quickly|before|after)\\b.*$").sub(str(one.about), "")
			if one.about in ["that", "this", "a call", "a hand", "a break", "a second", "a minute", "a moment"] or _m.refer.pick(str(one.about), [], false).items.is_empty() and _m.refer.building_in(str(one.about)).is_empty() and one.what == "bring" \
					and not (str(one.about).begins_with("your ") and Kinds.is_a_thing(str(one.about).get_slice(" ", str(one.about).get_slice_count(" ") - 1))): # "can i have your hammer?" -> it offers to make one
				one = {}
		var last: Dictionary = out[-1] if not out.is_empty() else {}
		var same := YourWords._has("^(?:and |then |and then |also |please |can you |could you |maybe )*(?:put|place|stand|set|hang|paint|color|colour|make|give|leave|keep|build|draw) (?:it|that|them|him|her|this)(?: (?:be|look|to be))? ((?!up$|down$|away$)[a-z].*)$", c)
		var called := YourWords._has("^(?:and |then |and then |please |can you |could you |maybe )*(?:call|name) (?:it|him|her|that|them) ([a-z][a-z' -]{0,26})$", c)
		if called and last.get("what", "") in ["build", "make", "draw"] and i > 0:
			last["how"] = ("%s, called %s" % [last.how, called.get_string(1)]).left(160)
			continue
		if same and last.get("what", "") in ["build", "make", "draw"] and i > 0: # "make a dragon and put it next to the lighthouse": that dragon
			last["how"] = ("%s, %s" % [last.how, same.get_string(1)]).left(160)
			continue
		if last.get("what", "") in ["build", "make", "draw", "tell", "change"] and (one.is_empty() or one.what == "change") and Deeds._is_a_change(c) and (one.is_empty() or Exchange._is(Exchange.ONES, c)) and _plain_order(c).is_empty():
			var more := "about" if last.what == "tell" else "how" # "a tower, big and red"
			last[more] = (last[more] + ", " + c).left(160)
			continue
		if one.is_empty():
			one = _plain_order(c)
		if one.is_empty():
			continue
		if told != "" and one.what in ["change", "cancel", "first", "apart", "lead"] and Deeds._names_in(one.about).is_empty():
			one.about = told
		elif i > 0 and one.what in ["change", "apart", "bring", "move", "turn", "name", "lead", "cancel", "first"] and YourWords._has("^(?:it|that|this|them|that one|this one|)$", str(one.about).strip_edges()) and not _m.refer._breath.is_empty():
			one.about = parts[i - 1]
		out.append(one)
	_m.refer.breath({})
	return out.slice(0, 4)


func order_in(said: String) -> Dictionary:
	var all := orders_in(said)
	return all[0] if not all.is_empty() else {}


func _plain_order(c: String) -> Dictionary:
	var draws := YourWords._has(Deeds.POLITE + "(?:draw|paint|sketch) (?:me |us )?(?:an? |the |some )?([a-z][a-z' -]{1,40})", c)
	var acts := YourWords._has(Deeds.POLITE + "(?:act (?:like|out|as)|pretend to be|be|show me how) (?:an? |the )([a-z][a-z' -]{1,30})", c)
	for row: Array in [["draw", draws], ["act", acts]]:
		if row[1]:
			var thing := _thing_in(row[1].get_string(1))
			if thing != "" and (row[0] == "draw" or _known_in(thing) != ""):
				return {"what": row[0], "about": thing, "how": c}
	var m := understand(c)
	if m.kind == "build":
		return {"what": "build", "about": m.about, "how": m.words, "building": m.building, "plain": true}
	if not m.kind in PLAIN or (m.kind in ["make", "look up"] and m.about == ""):
		return {}
	return {"what": m.kind, "about": m.about, "how": c if m.kind == "make" else "", "plain": true}


## Is that something for the clever one? What is simple, it answers faster by itself.
func is_hard(text: String, meant: Dictionary) -> bool:
	var words := text.split(" ", false).size()
	if meant.kind in SIMPLE and words < 7:
		return false
	var ones: Array = meant.get("ones", [])
	if ones.size() > 1 or words >= 9 or meant.kind in ["down", "shown", "why", "explains", "listens"]:
		return true
	if ones.size() == 1:
		return ones[0].what in ["change", "wish", "tell"] and ones[0].ask == ""
	return words >= 3 and meant.kind in ["", "topic", "i like", "me", "plans"]


## Who answers.
func _find_words(text: String, meant: Dictionary) -> void:
	var far := _m._world.far_mind
	if (meant.has("told") or meant.has("saying")) and (far.when != 2 or not far.is_there() or far.is_busy()): # that it can answer by itself, and right away
		_by_instinct(meant)
		return
	if far.is_there() and not far.is_busy() and not meant.has("quiet") and not meant.kind in ["private", "name", "in need"] and not YourWords.is_private(text) and (far.when == 2 or is_hard(text, meant)):
		_asking = true
		_m._think_of([_m._sign("?")])
		far.ask(_far_question(text, meant), _from_afar.bind(text, meant))
		return
	_nearby(text, meant)


func _nearby(text: String, meant: Dictionary) -> void:
	if meant.kind == "build":
		_order_a_building(meant)
	elif _m._world.brain.is_there() and meant.kind != "in need" and not meant.has("quiet"):
		_asking = true
		_m._think_of([_m._sign("?")])
		_m._world.brain.ask(_self(), _question(text, meant), FORM, _thought.bind(meant), true)
	else:
		_by_instinct(meant)


# --- The clever one ------------------------------------------------------------------------------

## Everything it needs to answer as this one of the two, right now.
func _far_question(text: String, meant: Dictionary) -> String:
	var f := _f()
	var world := _m._world
	var heard := _m._with_you.heard
	var o := world.other_of(_m.whose)
	var out := PackedStringArray(["You are the %s now. %s" % [_m.whose, _self()]])
	out.append("Doing right now: %s.%s" % [doing_now(), " The %s is %s." % [o.whose, o.talking.doing_now()] if o else ""])
	if _m.sharing.mad > 0.3:
		out.append("You are cross with them, because of %s." % _m.sharing.mad_about)
	var near := []
	for item: Dictionary in world.items_in(Rect2(CatMind._flat(_m._player.position), Vector2.ZERO).grow(9.0)):
		var name := World.name_of(item)
		if name != "" and not near.has(name):
			near.append(name)
	if not near.is_empty():
		out.append("Around you stand: %s." % ", ".join(PackedStringArray(near.slice(0, 14))))
	var hand := _m.showing.in_your_hand()
	if hand != "":
		out.append(hand)
	var made := world.names_made(6, _m.whose)
	if not made.is_empty():
		out.append("You made lately: %s." % ", ".join(PackedStringArray(made)))
	var known := Array(_m._with_you.told()).slice(0, 4) + heard.that_fit(text, 4)
	if known.is_empty() and not heard.kept.is_empty():
		known = [heard.kept[-1].says]
	if not known.is_empty():
		out.append("What you know about them and from them: %s" % " ".join(PackedStringArray(known.map(func(k: String) -> String: return k if k.ends_with(".") else k + "."))))
	var fact := heard.line_about(meant.about) if meant.about != "" else ""
	if fact == "" and meant.about != "":
		fact = Cards.fact_of(meant.about)
	if fact != "":
		out.append("You read about %s: \"%s\"" % [meant.about, fact.left(200)])
	var read := _m.curious.in_short()
	if read != "":
		out.append(read)
	var knows := _m.nerves.in_short()
	if knows != "":
		out.append(knows)
	if meant.get("since", "") != "":
		out.append("You two talked about %s before, %s." % [Cards.plural(meant.about), meant.since])
	out.append("What you could do right now:\n" + _m.deeds.possible())
	var before := PackedStringArray()
	for l: Array in lines.slice(-9, -1):
		if l[0] != "you" or not YourWords.is_private(l[1]):
			before.append(("They: " if l[0] == "you" else "You: ") + l[1])
	if not before.is_empty():
		out.append("Said before:\n" + "\n".join(before))
	var sense := ""
	for one: Dictionary in meant.ones:
		sense += _m.deeds.hint(one)
	if meant.has("shown"):
		sense = meant.shown.hint
	if meant.has("told"):
		sense = "They speak about one of the things here. True about it: \"%s\". " % Feelings._freshest(meant.told.says, [])
	elif meant.has("saying"):
		sense = "It's this kind of thing: %s. Something you might say: \"%s\". " % [meant.saying.kind, _m.smalltalk.answer(meant.saying)[0]]
	if sense == "":
		sense = now.hint(meant)
	if sense != "":
		out.append("What the game makes of it (it understands only simple sentences, you know better): " + sense)
	out.append("They say: \"%s\"" % text.replace("\"", "'").left(600))
	return "\n".join(out)


func _from_afar(answer: Dictionary, text: String, meant: Dictionary) -> void:
	_asking = false
	_m.thought.forget()
	var says := sayable(str(answer.get("say", "")))
	if says == "":
		_nearby(text, meant)
		return
	var tone: String = answer.tone if TONES.has(answer.get("tone")) else "plain"
	var more := sayable(str(answer.get("more", "")))
	var ones := []
	var cannot := ""
	var asks := ""
	for d: Variant in (answer.do if answer.get("do") is Array else []).slice(0, 4):
		if not d is Dictionary or str(d.get("what", "nothing")) == "nothing":
			continue
		var one := _m.deeds.weigh(str(d.get("what", "")), str(d.get("about", "")), str(d.get("how", "")))
		if not one.ok:
			cannot = one.why
			continue
		if one.ask != "" and asks == "":
			asks = _f().pick(_m.deeds.says(one)[0])
		ones.append(one)
	var asking: bool = answer.get("asks") == true or says.contains("?") or more.contains("?")
	if ones.is_empty() and cannot == "" and not asking: # it talks about it, but forgot to do it
		ones = meant.ones.filter(func(o: Dictionary) -> bool: return o.ok)
	if asks != "" and not says.contains("?"):
		says = asks
		more = ""
	elif cannot != "" and ones.is_empty():
		says = sayable("hm. %s." % cannot)
		tone = "plain"
		more = ""
	elif cannot != "":
		more = sayable("but %s." % cannot)
	if meant.has("shown") and meant.shown.asks != "" and not says.contains("?") and not more.contains("?"):
		more = _f().pick(meant.shown.says)
	var feels: Dictionary = FEELS.get(str(answer.get("feel", "")), {})
	if not feels.is_empty():
		_f().feel("what you said", feels)
	for line: Variant in (answer.remember if answer.get("remember") is Array else []).slice(0, 2):
		if line is String:
			_m._with_you.heard.remember(line, meant.about)
	_later(says, tone, "nothing", ones[0].get("name", ones[0].about) if not ones.is_empty() else meant.about, 0.1, meant, meant.shown.asks if meant.has("shown") else "")
	_reply.ones = ones
	_reply.more = more


# --- The small one on this computer ----------------------------------------------------------------

## What the small one says they meant, where nothing else knew: what that is called here.
const HEARD := ["small talk", "wants something", "question", "kind words", "unkind words", "feels bad", "good news", "joke", "goodbye"]
const HEARD_AS := {"kind words": "sweet", "unkind words": "mean", "feels bad": "down", "good news": "glad", "joke": "funny", "goodbye": "bye"}
const FORM := {"type": "object", "properties": {"understood": {"type": "boolean"}, "say": {"type": "string", "maxLength": 90}, "tone": {"type": "string", "enum": TONES}, "do": {"type": "string", "enum": DEEDS}, "about": {"type": "string", "maxLength": 30},
	"heard": {"type": "string", "enum": HEARD}},
	"required": ["heard", "understood", "say", "tone", "do", "about"]}


func _self() -> String:
	var f := _f()
	var bond := "You trust them." if f.you.trust > 0.4 else ("You don't trust them much." if f.you.trust < 0.05 else "You are still finding out who they are.")
	return Brain.who(f, _m.whose, "The only person in this world is much taller than you. %s%s Right now they talk to you." % [bond, " They hurt you before." if f.you.hurt > 0.3 else ""])


func _question(text: String, meant: Dictionary) -> String:
	var before := PackedStringArray()
	for l: Array in lines.slice(-6, -1):
		before.append(("They: " if l[0] == "you" else "You: ") + l[1])
	var heard := _m._with_you.heard
	var fact := heard.line_about(meant.about) if meant.about != "" else ""
	if fact == "" and meant.about != "":
		fact = Cards.fact_of(meant.about)
	var more := now.hint(meant)
	for one: Dictionary in meant.ones:
		more += _m.deeds.hint(one)
	if meant.has("shown"):
		more += meant.shown.hint
	var kept := heard.that_fit(text, 2)
	if not kept.is_empty():
		more += "They told you before: %s. " % "; ".join(PackedStringArray(kept))
	if meant.kind == "down":
		more += "They don't feel well. Be close, be kind, no advice. "
	elif meant.kind == "plans":
		more += "Your plans: %s. " % _my_plans()
	if _m.sharing.mad > 0.3:
		more += "You are cross with them because of %s. " % _m.sharing.mad_about
	more += _m.showing.in_your_hand()
	if meant.get("since", "") != "":
		more += "You two talked about %s before, %s. " % [Cards.plural(meant.about), meant.since]
	var theirs := heard.one(YourWords.HOWS, meant.about)
	if theirs != "" and _m._rng.randf() < 0.35:
		more += "A word they often use, and that you like: \"%s\". You may use it. " % theirs
	if heard.called != "":
		more += "They are called %s. " % heard.called
	return "%sThey say: \"%s\"\n%s%s\nAnswer as yourself: at most 12 words, small letters, plain and honest, no emoji. You like them and want to help. \"heard\" is what they mean by it. \"do\" is what you'll do about it (nothing, if in doubt), \"about\" is the one thing it's about, or empty. If it makes no sense to you, say so in your own way and set understood to false." % [
			"\n".join(before) + "\n" if not before.is_empty() else "", text.replace("\"", "'").left(300), more, "You are doing this right now: %s.%s" % [doing_now(), " You know this about it: " + fact if fact != "" else ""]]


func _thought(answer: Dictionary, meant: Dictionary) -> void:
	_asking = false
	_m.thought.forget()
	var says := sayable(str(answer.get("say", "")))
	if says == "" or not TONES.has(answer.get("tone")):
		_by_instinct(meant)
		return
	if meant.kind in ["order", "shown"]: # what happens is settled, it only finds the words
		var says_it := _own_words(meant)
		if says_it[2] != "" and not says.contains("?"):
			says = says_it[0]
		_later(says, answer.tone, "nothing", meant.about, 0.2, meant, says_it[2] if meant.kind == "shown" else "")
		_reply.ones = meant.ones
		return
	if meant.kind == "" and HEARD_AS.has(answer.get("heard")):
		_it_matters({"kind": HEARD_AS[answer.heard], "about": ""})
		meant.kind = HEARD_AS[answer.heard]
		meant.about = ""
	var deed: String = answer.do if DEEDS.has(answer.get("do")) else "nothing"
	# It may say it does something. Whether it's asked for is not up to the model.
	if deed != meant.kind and not (deed in Deeds.FREELY and _f().you.warmth > 0.1):
		deed = "nothing"
	if meant.get("will", "") != "": # that's settled already
		deed = meant.will
	elif not meant.ones.is_empty():
		deed = meant.kind
	var about := YourHands.clean_word(str(answer.get("about", "")).to_lower())
	if meant.about != "":
		about = meant.about
	if answer.get("understood") == false and meant.kind == "" and meant.about != "":
		deed = "look up"
		about = meant.about
	_later(says, answer.tone, deed, about, 0.2, meant, "what is" if meant.kind == "" and meant.about != "" and says.contains("?") else "")


## Only what it can say out loud: its own letters, nothing unkind.
static func sayable(text: String) -> String:
	var out := ""
	for letter in Gate.plain(text).to_lower().replace("’", "'"):
		if letter == " " or Words.FONT.has(letter.to_upper()):
			out += letter
	out = Gate.cut(out.strip_edges(), 84)
	return out if out.length() > 1 and Gate.kind_words(out) and not YourWords.is_rude(out) else ""


# --- Answering by itself ---------------------------------------------------------------------

func doing_now() -> String:
	var job := _m.job
	var name := World.name_of(job) if job.has("recipe") else ""
	match _m.doing:
		"work", "imagine", "go", "move": return "building %s" % Cards.a(name) if name != "" else "building something"
		"draw": return "drawing %s" % Cards.a(name) if name != "" else "drawing"
		"tap", "tap_up": return "reading on the computer"
		"ponder": return "thinking"
		"play", "play_wait", "play_go", "game": return "trying something out"
		"look", "look_go", "carry", "lift", "lift_go": return "putting things where they belong"
		"petted": return "being petted"
		"tap_go": return "on the way to the computer"
		"sleep", "bed_go", "hang": return "sleeping" if _m.doing != "bed_go" else "on the way to bed"
		"pave", "pave_go": return "laying a path"
		"floor", "measure_go": return "measuring something"
		"build": return "building something"
		"act", "act_go": return "playing pretend"
		"skill", "skill_go", "try_wait": return "practicing something"
		"feast_go", "host_go": return "getting a party ready"
		"tend_go", "tally_go": return "looking after its things" if _m.whose == "cat" else "looking after his things"
		"give_go", "bring_go", "show_go": return "carrying something to somebody"
		"visit_go", "revisit_go", "past_go", "look_at", "gaze": return "looking at things"
		"follow_go", "lead_go": return "walking with you"
		"play_go", "game_go", "runner": return "playing"
		"wander", "avoid", "step_back": return "walking around"
	return "nothing much"


## Where it is, for somebody who asks: "by the computer", "in the library", "next to the whale".
func whereabouts() -> String:
	var world := _m._world
	var at := CatMind._flat(_m.cat.position)
	var you := CatMind._flat(_m._player.position)
	var b := world.buildings.around(at)
	if not b.is_empty():
		var name := str(b.get("name", ""))
		return "at home" if name == "home" else "in %s" % (name if name.contains("'s ") or name.begins_with("the ") else "the " + name)
	if at.length() < 5.5:
		return "by the computer"
	if at.distance_to(you) < 2.5:
		return "right next to you"
	var best := {}
	for item: Dictionary in world.items_in(Rect2(at, Vector2.ZERO).grow(4.0)):
		if item.has("recipe") and (best.is_empty() or World.spot_of(item).distance_to(at) < World.spot_of(best).distance_to(at)):
			best = item
	if not best.is_empty():
		return "next to %s" % Referring.called(best)
	return "over there" if at.distance_to(you) < 14.0 else "out there, a bit further"


## What a building is for, in what was said around the word for it.
func _named_for(hit: RegExMatch) -> String:
	var what := _thing_in(RegEx.create_from_string("\\b(?:" + LOOKS + "|" + "|".join(PackedStringArray(Manner.PAINTS.keys())) + ")\\b").sub(hit.get_string(1), "", true))
	if what == "": # "a room for owls"
		var after := Deeds._hit("^,? ?(?:for|of|about|full of) (.+)$", hit.get_string(3))
		what = _thing_in(after.get_string(1)) if after else ""
	return what if what != "" else hit.get_string(2)


## You want a building. He is the one who does that. The cat passes it on.
func _order_a_building(meant: Dictionary) -> void:
	var f := _f()
	var world := _m._world
	var says := ""
	var takes := false
	var busy := not world.buildings.unfinished().is_empty() or not world.buildings.requests.is_empty()
	var what: String = "%s %s" % [meant.about, meant.building] if meant.about != meant.building else meant.building
	if world.friend == null:
		says = "i only do small things.|walls are hard. i'm one cat."
	elif f.you.hurt > 0.5:
		says = "no. not after that." if _m.whose == "cat" else "build it yourself.|no walls for you today."
	elif not Gate.kind_words(what):
		says = "hm. no."
	elif not world.friend.architect.request(meant.about, "you", meant.words, meant.building):
		says = "he has too many already.|he is doing that one." if _m.whose == "cat" else "that's on my list already.|too many orders. let me finish one."
	else:
		takes = true
		_m.refer.goes_on()
		_m.deeds.latest = {"about": Deeds._order_name(meant.about, meant.building), "what": "build"}
		if _m.whose == "cat":
			says = "i'll tell him.|he does the walls. i'll tell him."
		else:
			says = ("%s! after this one.|okay. you're next. %s." if busy else "%s! yes. yes. let me measure.|%s. finally. a real order.").replace("%s", Cards.a(what))
			f.feel("you ordered a building", {"joy": 0.2, "pride": 0.15, "interest": 0.2, "you.warmth": 0.02}, "%s wants %s. From me! I'm sharpening everything." % [Senses._first(f.your_name()), Cards.a(what)])
	_later(f.pick(says), "idea" if takes else "plain", "nothing", meant.about, 0.5 + _m._rng.randf() * 0.8, meant)


## What some words do to it, whoever finds the answer.
func _it_matters(meant: Dictionary) -> void:
	var f := _f()
	var who := Senses._first(f.your_name())
	match meant.kind:
		"i like": _m._with_you.believe("likes:" + meant.about, 1.0, 0.35)
		"leave": f.feel("you sent it away", {"company": -0.12, "you.hurt": 0.04}, "%s wanted to be alone. I know that feeling." % who)
		"sweet": f.feel("you said something nice", {"joy": 0.18, "company": 0.15, "you.warmth": 0.03, "you.trust": 0.01, "you.hurt": -0.05}, "%s said something nice. I'm keeping it." % who)
		"mean": f.feel("you said something mean", {"joy": -0.2, "company": -0.15, "you.hurt": 0.14, "you.trust": -0.05}, "%s said a mean thing. I don't know what I did." % who)
		"sorry":
			_m.sharing.mad = maxf(_m.sharing.mad - 0.7, 0.0)
			f.feel("you said sorry", {"calm": 0.12, "you.hurt": -0.2, "you.trust": 0.02}, "%s said sorry. That's a small word and it works." % who)
		"thanks": f.feel("you thanked it", {"pride": 0.12, "you.warmth": 0.02}, "")
		"name":
			_m._with_you.heard.called = meant.about
			f.feel("you told it your name", {"company": 0.15, "you.trust": 0.03, "you.warmth": 0.03, "you.curiosity": 0.1}, "")
		"in need": f.feel("something is very wrong with you", {"company": 0.2, "you.warmth": 0.06}, "")
		"private": f.feel("you told it something that's yours", {"company": 0.08, "you.trust": 0.01}, "")


func _by_instinct(meant: Dictionary) -> void:
	var f := _f()
	var heard := _m._with_you.heard
	var cat := _m.whose == "cat"
	var about: String = meant.about
	var says := ""
	var tone := "plain"
	var deed := "nothing"
	var question := ""
	var said_now: String = meant.get("said", meant.get("text", ""))
	var bare: bool = f.you.hurt > 0.45
	if meant.kind in ["order", "shown"]:
		var it := _own_words(meant)
		_later(it[0], it[1], "nothing", about, 0.4 + _m._rng.randf() * 0.6, meant, it[2] if meant.kind == "shown" else "")
		_reply.ones = meant.ones
		if meant.ones.size() > 1:
			_reply.more = f.pick(_m.deeds.says(meant.ones[1])[0], it[0])
		return
	if meant.has("told"):
		var told: Dictionary = meant.told
		if not told.ask.is_empty():
			_m.refer.open = {"ask": told.ask, "said": told.get("again", meant.said.rstrip("?!., ")), "what": told.what, "until": f.age + Deeds.SURE_FOR * maxf(_m.pace, 1.0)}
		_later(f.pick(told.says), told.tone, "nothing", about, 0.4 + _m._rng.randf() * 0.6, meant, "own" if told.says.contains("?") else "")
		if told.has("betters"):
			_m.deeds.offer(told.item, told.betters)
		if told.has("lead"):
			_reply.lead = told.lead
		if told.has("offers"):
			_m.deeds.do(_m.deeds._offered({}, told.offers))
		return
	_m.smalltalk.before = _m.smalltalk.last_kind
	if _m.smalltalk.last_kind != "":
		_m.smalltalk.kinds.append(_m.smalltalk.last_kind)
		_m.smalltalk.kinds = _m.smalltalk.kinds.slice(-3)
	_m.smalltalk.last_kind = meant.saying.kind if meant.has("saying") else (meant.kind if meant.kind in ["bye", "tired", "down", "glad", "sweet", "sorry", "thanks", "hello", "how", "love", "why", "sleep", "thing"] else "")
	if meant.has("saying"):
		var row := _m.smalltalk.answer(meant.saying)
		if f.you.hurt > 0.5 and row[2] != "":
			row[2] = ""
		_later(row[0], row[1], row[2] if row[2] != "" else "nothing", "", 0.4 + _m._rng.randf() * 0.7, meant, meant.saying.question)
		return
	var own := now.by_instinct(meant, meant.get("will", ""))
	if not own.is_empty():
		deed = meant.get("will", "") if meant.get("will", "") != "" else "nothing"
		if meant.kind == "more" and own[0].contains("read more|"): # it has nothing left to say about that
			deed = "look up"
		_later(f.pick(own[0]), own[1], deed, about, 0.5 + _m._rng.randf() * 0.8, meant)
		return
	match meant.kind:
		"hello":
			says = "hello. i was hoping you'd come.|hi. look, i'm here.|oh. it's you. good." if cat else "hey hey.|hello, tall one!|hi. what did you bring? doesn't matter. hi."
			tone = "happy"
			if bare or _m.sharing.mad > 0.45:
				says = "hello. i'm still mad. a little.|hi. put %s back and we're good." % Feelings.the(_m.sharing.mad_about) if _m.sharing.mad_about != "" else "hello. be nice today, okay?"
				tone = "sad"
			elif heard.called != "" and _m._rng.randf() < 0.5:
				says = "hello, %s.|%s. hi. i was thinking about you." % [heard.called, heard.called] if cat else "%s! what did you bring?|look who it is. %s." % [heard.called, heard.called]
		"wake":
			says = "mm. okay. i'm up.|is it you? then it's fine." if cat else "five more. oh. it's you. okay.|what? did i miss something?"
			tone = "sleepy"
		"pet":
			says = "yes. always. the %s, please." % _m.petting.favorite() if cat else "about time. the %s, if you're asking." % _m.petting.favorite()
			tone = "happy"
			deed = "come"
		"bye":
			says = "already? okay. i'll be here.|come back. i'll have something new." if cat else "leaving? fine. bring something back.|don't be long. it gets quiet."
			tone = "sad"
		"miss":
			says = "i missed you, too. i didn't know the word for it.|you're here now. that's the good part." if cat else "me? miss you? yes. a lot.|finally. i saved you a spot."
			tone = "happy"
			deed = "come"
			f.feel("you two missed each other", {"company": 0.25, "joy": 0.15, "you.warmth": 0.04, "you.missing": -0.6}, "We both missed each other. At the same time. In two places.")
		"down":
			says = "come here. or i come to you.|i'll sit with you. we don't have to talk." if cat else "hey. who was it? i have teeth.|sit. i'm warm, use that."
			deed = "come"
			f.feel("you don't feel well", {"company": 0.15, "you.warmth": 0.04, "you.trust": 0.03}, "%s isn't all right today. I don't know what to do about it. I'll be near." % Senses._first(f.your_name()))
		"glad":
			says = "good. i like it when you are.|i can see it. your steps are different." if cat else "ha. it's catching. now me, too.|good! did you find something?"
			tone = "happy"
			f.feel("you are happy", {"joy": 0.12, "company": 0.1, "you.warmth": 0.02})
		"tired":
			says = "then sit. i'll be quiet next to you.|you can close your eyes. i'll look out." if cat else "sleep is free. take some.|sit down. i'll keep the noise to myself. mostly."
			deed = "come"
		"bored":
			deed = "play"
			says = "then come. i know a game.|i have something. wait." if cat else "bored? here? come with me.|ha. not with me around."
			tone = "happy"
		"plans":
			var mine := _my_plans()
			says = ("%s. do you want something, too?" if cat else "%s. unless you have something better.") % mine if mine != "" else ("nothing yet. do you have an idea?|i don't know. what would you like?" if cat else "wide open. give me something good.")
			tone = "idea"
		"made":
			var names: Array = _m._world.names_made(3, _m.whose)
			says = "%s. do you want to see one?" % ", ".join(PackedStringArray(names.map(func(n: String) -> String: return Cards.a(n)))) if not names.is_empty() else "nothing yet. it's all still in my head."
			tone = "happy"
		"can":
			var learned: Array = _m._world.abilities.library.keys().slice(-2).map(func(n: String) -> String: return _m._world.abilities.about(n).get("doing", ""))
			says = ("i make things. i paint. i look things up.%s ask me." if cat else "build houses. find things. know things.%s try me.") % (" %s." % ", ".join(PackedStringArray(learned)) if not learned.is_empty() else "")
		"other":
			var o: CatMind = _m._world.other_of(_m.whose)
			if o == null:
				says = "there's nobody. only you and me."
			else:
				says = ("he's %s. i can hear it.|he's %s. he's all right." if cat else "the cat? %s. as always.|%s. in its own world. i like it.") % [o.talking.doing_now(), o.talking.doing_now()]
		"me":
			var of_you := Array(_m._with_you.told()) + heard.kept.filter(func(k: Dictionary) -> bool: return k.about == "" or not k.says.contains(": ")).map(func(k: Dictionary) -> String: return YourWords.to_you(k.says))
			says = "of course. %s" % sayable(of_you[_m._rng.randi() % of_you.size()]) if not of_you.is_empty() else ("of course. you're the tall one. i like you." if cat else "hard to forget. you're the one with the hands.")
			tone = "happy"
		"name":
			says = "%s. okay. i'll keep that.|%s. that fits you." % [about, about] if cat else "%s. good for calling across a room.|%s. noted. no refunds." % [about, about]
			tone = "happy"
		"private" when YourWords._has("\\b(?:address|password|passcode|pin|phone|number|e-?mail|account|street|live)\\b|@|\\d{4,}", meant.get("said", "password")) == null:
			var row := _m.smalltalk.by_form(meant.said)
			says = row[0]
			tone = row[1]
			about = ""
		"private":
			says = "that stays with me.|okay. i won't write that down." if cat else "my lips are sealed. both of them.|that one i don't trade."
		"how":
			var mood := f.mood()
			if _m.sharing.mad > 0.3:
				mood = "mad about %s" % _m.sharing.mad_about
			says = "%s, i think.|a bit %s today." % [mood, mood] if cat else "%s. you?|%s. and hungry for shiny things." % [mood, mood]
		"doing":
			var now := doing_now()
			says = IDLE[_m.whose] if now == "nothing much" else "%s.|can't you see? %s." % [now, now] if cat else "%s. want to see?|%s. don't touch." % [now, now]
		"who": says = "i'm the cat.|i live here. i put things in it." if cat else "raccoon. finder of things.|i'm the one with the good paws."
		"love":
			var top := f.favorite()
			says = "%s.|%s. i could go on for days." % [Cards.plural(top), Cards.plural(top)] if top != "" else "i don't know yet.|quiet. and corners."
			tone = "idea"
		"like", "topic", "what is", "i like":
			var s: Dictionary = f.subjects.get(about, {})
			var line := heard.line_about(about) # what it read because of you
			var fact := YourWords.in_its_words(line if line != "" else Cards.fact_of(about), about) if line != "" or Cards.fact_of(about) != "" else ""
			if meant.kind == "what is" and fact != "":
				says = fact
				tone = "idea"
			elif s.is_empty() and not Cards.can_make(about):
				var take := Takes.on(about, _m.whose)
				var whole := about.contains(" ") and Takes.sort_of(about) == "" and not Array(about.split(" ")).all(func(w: String) -> bool: return Spelling.is_a_word(w))
				if meant.kind == "what is" and (about.contains(" ") and Takes.what_is(about) == "" or YourWords._has("\\b(?:capital|name|height|age|price|speed|president|king|queen|population|size|year|date|author|end|start|reason) of\\b", said_now)): # a question with one right answer
					take = ""
					says = "i don't know. i'll look it up.|good question. i'll go and read." if cat else "no idea. but the computer has one.|hm. give me a minute with the web."
				var you_did: bool = meant.kind == "topic" and YourWords._has("^(?:i|my|we|our|he|she|they)\\b", said_now) != null
				var about_it: bool = YourWords._has("^(?:the |my |a |an |i think )?[a-z' -]{3,24}? (?:is|are|was|were|looks?|sounds?|tastes?|smells?) (?!there\\b|a |an |the |in |on |at )", said_now) != null and meant.kind == "topic" or YourWords._has("^i(?:'m| am| am trying| want| started| have started|'m trying)? (?:learning |to learn |learning how )", said_now) != null
				if says != "":
					tone = "idea"
				elif about_it: # "football is boring"
					var row := _m.smalltalk.by_form(said_now)
					says = row[0]
					tone = row[1]
				elif whole: # somebody's name
					says = "%s? we never met. what are they like?|%s. tell me about them. i'll look, too." % [about, about] if cat else "%s? should i know them?|%s. rings a bell. a small one. who's that?" % [about, about]
					tone = "idea"
				elif meant.kind == "what is" and Takes.what_is(about) != "":
					says = ("%s? %s, i think.|as far as i know: %s." if cat else "%s? %s. everybody knows that.|easy. %s.") % [Takes.a(about), Takes.what_is(about), Takes.what_is(about)]
					tone = "idea"
				elif take != "" and not (you_did and _m._rng.randf() < 0.25):
					says = take
					tone = "idea"
				elif Spelling.is_common(about, 1) and not Kinds.is_a_thing(about) or you_did: # it's about you, not about that
					var row := _m.smalltalk.by_form(said_now)
					says = row[0]
					tone = row[1]
				else:
					says = ("%s? tell me about it. what's it like?|%s. i want to know everything about that. what do you like about it?" if cat else "%s? go on, i'm curious. what's it like?|%s! i'll look it up. what do i need to know?") % [about, about]
					tone = "idea"
					question = "what is"
				deed = "look up"
			elif s.get("fondness", 0.0) < -0.3:
				says = "not %s.|i don't like %s. they feel wrong." % [Cards.plural(about), Cards.plural(about)]
			elif s.get("interest", 0.3) > 0.55:
				says = fact if fact != "" and _m._rng.randf() < 0.6 else "%s. yes.|you want to talk about %s? good." % [Cards.plural(about), Cards.plural(about)]
				tone = "idea"
			else:
				says = "%s are fine.|i know %s. a little." % [Cards.plural(about), Cards.plural(about)] if cat else "%s? i've seen better.|%s. hm. could be useful." % [Cards.plural(about), Cards.plural(about)]
				if Takes.on(about, _m.whose) != "":
					says = Takes.on(about, _m.whose)
					tone = "idea"
		"make":
			deed = "make"
			if not _would("make", about):
				deed = "nothing"
				says = "not right now. i'm still upset." if cat else "ask me again when i'm not mad."
			elif not Cards.can_make(about):
				says = "yes. i'll look at a real one first, so it gets its own face.|okay. let me see one from all sides. then i make it.|i want to do it right. i'll look one up, then i start." if cat else "on it. let me look at how the others do it. then i do it better.|give me a minute with the pictures. then i build it.|sure! first a bit of research. i call it stealing with my eyes."
				tone = "idea"
			else:
				says = "%s. okay. i'll think about how.|yes. i see it already." % Cards.a(about) if cat else "%s? easy.|okay. mine will be better than you think." % Cards.a(about)
				tone = "idea"
			if about == _picked and f.age - _picked_at < 30.0 and deed == "make":
				_picked = ""
				says = ("then %s. that's like that, i think.|i know something like that. %s.|hm. ... %s. yes?" if cat else "say no more. %s.|got it. %s. trust me.|easy. %s. that's the most like that i know.").replace("%s", Cards.a(about))
		"look up":
			deed = "look up"
			says = "%s. i'll look.|okay. i'll read about it." % about if cat else "on it.|%s. let's see what they hide." % about
			tone = "idea"
		"come":
			deed = "come" if _would("come") else "nothing"
			says = ("coming.|okay." if cat else "what do you have?|coming, coming.") if deed == "come" else ("not yet. i'm still upset." if cat else "you come here. and say sorry.")
		"leave":
			deed = "leave"
			says = "i was going anyway.|okay."
			tone = "sad" if f.you.warmth > 0.2 else "plain"
		"play":
			deed = "play" if _would("play") else "nothing"
			says = ("okay. but i pick." if cat else "yes. yes. now.") if deed == "play" else "later.|i'm not in a playing mood."
			tone = "happy" if deed == "play" else "plain"
		"sleep":
			deed = "sleep" if f.now.energy < 0.1 else "nothing"
			says = "good night.|you, too." if deed == "sleep" else ("i'm not tired.|there's too much to do." if cat else "night is when it gets good.")
			tone = "sleepy" if deed == "sleep" else "plain"
		"sweet":
			says = "oh. i like you, too.|okay. thank you. i'll keep that one.|you're my favorite tall one." if cat else "i know. say it again.|aw. go on.|you have good taste. you're not bad either."
			tone = "happy"
		"mean":
			says = "that wasn't nice.|okay." if cat else "takes one to know one.|rude."
			tone = "sad" if cat else "angry"
			deed = "leave" if f.who.bold < 0.2 else "nothing"
		"sorry":
			says = "it's okay now.|okay." if cat else "fine. you owe me one.|okay. forgotten. mostly."
		"thanks":
			says = "you're welcome.|for you, always." if cat else "any time.|that'll be one button."
		"yes", "no": says = "okay.|hm."
		"in need":
			says = "i'm staying right here. please call someone, too. a person who can hold you." if cat else "hey. sit with me. and call somebody who knows how to help. now, please."
			tone = "sad"
			deed = "come"
		"surprise":
			var liked: Array = f.subjects.keys().filter(func(n: String) -> bool: return Cards.can_make(n) or not ModelShelf.find(n).is_empty())
			about = liked[_m._rng.randi() % liked.size()] if not liked.is_empty() else ""
			says = ("okay. i know what. don't look.|yes. i have something in my head." if cat else "ha. close your eyes. not really. but later.|you asked for it.") if about != "" else "i have to find something first. wait."
			tone = "idea"
			deed = "make" if about != "" else "nothing"
		"learned":
			var facts: Array = f.subjects.keys().filter(func(n: String) -> bool: return Cards.fact_of(n) != "")
			facts.sort_custom(func(a: String, b: String) -> bool: return f.subjects[a].interest > f.subjects[b].interest)
			facts = facts.slice(0, 5)
			about = facts[_m._rng.randi() % facts.size()] if not facts.is_empty() else ""
			if about != "":
				says = YourWords.in_its_words(Cards.fact_of(about), about)
			else:
				var likes: Array = f.subjects.keys().filter(func(n: String) -> bool: return Kinds.is_a_thing(n) and f.subjects[n].interest > 0.2)
				likes.sort_custom(func(a: String, b: String) -> bool: return f.subjects[a].interest > f.subjects[b].interest)
				about = likes[_m._rng.randi() % mini(likes.size(), 4)] if not likes.is_empty() else ""
				var them := Cards.plural(about) if about != "" else ""
				says = "not much yet. the web is big.|i'm still looking." if cat else "still digging.|ask me after my next round on the web."
				if them != "":
					says = ("that there's more about %s than fits in one evening.|i only looked at %s so far. for long. it was worth it.|that %s look different from behind. nobody says that." if cat else "that people argue about %s. online. for years.|i got stuck on %s. ask me tomorrow, i'll be unbearable.|that %s are way more complicated than they look.").replace("%s", them)
			tone = "idea"
		"nevermind": says = "okay. it's gone.|all right. another time." if cat else "never minded.|okay. your loss."
		"guess":
			says = "what? tell me.|i can't guess. tell me." if cat else "what? what? say it.|you found something shiny."
			tone = "idea"
			question = "own"
		"funny":
			says = "you laughed. i'll remember how.|is that a good one? then i'll do it again." if cat else "i know. i practice.|ha. i have more of those."
			tone = "happy"
			f.feel("you laughed", {"joy": 0.12, "company": 0.1, "you.warmth": 0.02}, "%s laughed. It sounded round." % Senses._first(f.your_name()))
		"dislike":
			says = "oh. what's wrong with it?|you don't? tell me what to change." if cat else "hm. what would you do with it?|not good? say how, then."
			if YourWords._has("\\bi (?:really |just |absolutely |kinda )*(?:hate|dislike|don't (?:really )?(?:like|love)|can't stand) (?!it\\b|this|that|these|those|the\\b|your|them)", str(meant.get("said", ""))): # that's something out there
				says = "you don't? is it the sound, the smell, or what it does?|okay. then we keep it out of here.|hm. was it always like that, or did something happen?" if cat else "noted. it's banned. i'll make a sign.|same. probably. what did it do to you?|then more for somebody else. good riddance."
			tone = "sad"
			question = "own"
		"quiet": says = "i can do that. i'm good at it.|okay." if cat else "fine. lips shut.|quiet. me. okay."
		"computer":
			if _m._desk:
				_m._desk.make_room()
			says = "okay. your turn.|it's yours. it's still warm." if cat else "all yours. don't close my pages.|fine. your turn."
		"time":
			var clock := Time.get_time_dict_from_system()
			var it_is := "%d:%02d" % [clock.hour, clock.minute]
			says = "%s. the big screen says so, too.|it's %s." % [it_is, it_is] if cat else "%s. why, are you leaving?|%s. plenty left." % [it_is, it_is]
		"wonders":
			var line := heard.line_about(about)
			var fact := YourWords.in_its_words(line if line != "" else Cards.fact_of(about), about) if line != "" or Cards.fact_of(about) != "" else ""
			says = "i don't know. i'll look it up.|good question. i'll go and read." if cat else "no idea. but the computer has one.|hm. give me a minute with the web."
			if fact != "" and _m._rng.randf() < 0.5:
				says = fact
			elif YourWords._has("^(?:is|are|do|does|can|was|were|isn't|aren't) ", said_now) and Takes.on(about, _m.whose) != "": # "are sharks dangerous?"
				says = Takes.on(about, _m.whose)
			deed = "look up"
			tone = "idea"
		_:
			if about != "" and not Spelling.is_common(about, 2) and not (Spelling.is_a_word(about) and not Kinds.is_a_thing(about)):
				_m._think_of([_m._sign("?")])
				says = "%s? what's that?|i don't know the word %s." % [about, about]
				tone = "idea"
				deed = "look up"
				question = "what is"
			else:
				var row := _m.smalltalk.by_form(meant.get("said", meant.get("text", "")))
				says = row[0]
				tone = row[1]
				deed = row[2]
				about = row[3]
	says = f.pick(says)
	var again := _we_had_that(meant)
	if again != "" and question == "":
		says = again if says.length() + again.length() > 80 else again + " " + says
	elif question == "":
		says = heard.flavored(says, tone, about)
	_later(says, tone, deed, about, 0.5 + _m._rng.randf() * (1.4 - 0.6 * f.who.open), meant, question)


## You talked about this before. It noticed.
func _we_had_that(meant: Dictionary) -> String:
	var since: String = meant.get("since", "")
	var t: Dictionary = _m._with_you.heard.talks.get(meant.about, {})
	if since == "" or not meant.kind in ["like", "i like", "topic", "what is"] or (since == "today" and t.get("times", 0) < 4) or not _m.senses.ready_for("again " + meant.about, 900.0):
		return ""
	var many := Cards.plural(meant.about)
	if since == "today":
		return "%s again." % many if _m.whose == "cat" else "%s, %s. always %s." % [many, many, many]
	return "%s again. like %s." % [many, since] if _m.whose == "cat" else "%s! you had those %s, too." % [many, since]


## It likes to do what you ask for. It has to be upset about something not to.
func _would(what: String, about := "") -> bool:
	var f := _f()
	var pull: float = 0.85 + 0.3 * f.you.warmth + 0.2 * f.you.trust - 1.2 * f.you.hurt - 0.6 * _m.sharing.mad
	match what:
		"play": pull += 0.5 * f.who.playful + 0.4 * f.now.energy
		"make": pull += 0.4 * (f.subjects[about].interest if f.subjects.has(about) else 0.4) - 0.15
		"come": pull += 0.25 - 0.3 * maxf(-f.now.company, 0.0)
	return _m._rng.randf() < pull


## It thought of something itself: "yes" is an order for it. "?" is for anything you name.
func suggests(idea: String) -> void:
	if idea == "?":
		_wish = {"verb": "build" if _m.whose == "raccoon" else "make", "until": _f().age + 70.0 * maxf(_m.pace, 1.0)}
		return
	_ideas = [idea]
	_ideas_at = _f().age
	_favorite = 0


## The words for what you answered, a moment later.
func answers_with(says: String, tone: String, question := "") -> void:
	_later(says, tone, "nothing", "", 0.6, {"kind": "talk"}, question)


func _later(says: String, tone: String, deed: String, about: String, wait: float, meant := {}, question := "") -> void:
	_reply = {"says": says, "tone": tone, "deed": deed, "about": about, "meant": meant, "question": question, "ones": [], "more": ""}
	_wait = wait


func tick(delta: float) -> void:
	_m.tales.tick(delta)
	if _wait < 0.0:
		if _also != "" and not _asking:
			_also_in -= delta
			if _also_in < 0.0:
				var rest := _also
				_also = ""
				if _m.doing != "sleep" and _f().you.hurt < 0.8:
					hear(rest, true)
		return
	_wait -= delta
	if _wait >= 0.0:
		return
	var r := _reply
	_reply = {}
	var kind: String = r.meant.get("kind", "")
	_also_in = 1.4 + r.says.length() * 0.045 # so there's time to read it before it gets to your second question
	if r.says != "":
		var said := speak(r.says, r.tone)
		if said != "":
			now.goes_on(said, r.about, kind, r.deed, r.question)
			Takes.told(said)
			var o: CatMind = _m._world.other_of(_m.whose)
			if o and o.feelings and kind != "overheard":
				o.talking.overheard(kind, r.about)
	if r.has("lead"):
		_m.deeds.lead_to(r.lead)
	for one: Dictionary in r.ones:
		_m.deeds.do(one)
	if r.ones.is_empty():
		_act_on(r.deed, r.about, r.meant.get("text", "") if kind == "change" else ("" if r.meant.get("ones", []).is_empty() else r.meant.ones[0].how))
	if r.more != "" and _wait < 0.0:
		_later(r.more, r.tone, "nothing", r.about, 1.6 + r.says.length() * 0.03, {"kind": kind}, "")


# --- Hearing the two of you --------------------------------------------------------------------

## You talk with the other one, and it can hear that. Mostly it keeps out of it.
func overheard(kind: String, about: String) -> void:
	var f := _f()
	var o: CatMind = _m._world.other_of(_m.whose)
	if f.asleep or _m.doing == "sleep" or _wait >= 0.0 or _asking or kind in ["name", "private"] or _m._here().distance_to(o._here()) > 11.0:
		return
	var s: Dictionary = f.subjects.get(about, {}) if about != "" else {}
	var love: float = s.get("interest", 0.2)
	if about != "" and not s.is_empty():
		s.interest = minf(love + 0.04, 1.0)
	var pull: float = 0.05 + 0.2 * love * float(about != "") + 0.1 * f.who.open + 0.1 * f.them.rivalry + (0.25 if kind in ["sweet", "mean"] else 0.0)
	if _m._rng.randf() > pull or not _m.senses.ready_for("overheard", 700.0):
		return
	var cat := _m.whose == "cat"
	var many := Cards.plural(about) if about != "" else ""
	var says := ""
	var tone := "plain"
	match kind:
		"sweet":
			f.feel("you said something nice to %s" % f.their_name(), {"company": -0.05, "them.rivalry": 0.06, "you.curiosity": 0.1}, "%s said something nice. Not to me. I was right here." % Senses._first(f.your_name()))
			says = "i'm here, too.|that was for him. okay." if cat else "and me? i'm right here.|i was good, too. just saying."
		"mean":
			if f.them.liking > 0.3:
				f.feel("you were mean to %s" % f.their_name(), {"calm": -0.1, "you.trust": -0.03, "them.liking": 0.03}, "%s was mean to %s. I didn't like how that sounded." % [Senses._first(f.your_name()), f.their_name()])
				says = "don't talk to him like that.|he didn't do anything." if cat else "hey. that's my cat.|not nice. i'm watching you."
			else:
				says = "" if cat else "ha."
		_:
			if about == "":
				return
			if s.is_empty() and not Cards.can_make(about):
				f._meet(about, 0.5)
				says = "%s. i heard that. i don't know it either." % about if cat else "%s? who has %s? where?" % [about, about]
			elif s.get("fondness", 0.0) < -0.3:
				says = "not %s." % many if cat else "%s? again? no." % many
			elif love > 0.5:
				says = "%s. i know about those. if you want.|he forgot the best part about %s." % [many, many] if cat else "psst. ask me about %s. i know more.|i have %s, too. better ones." % [many, many]
				tone = "idea"
			else:
				says = "you two talk about %s a lot.|%s. hm." % [many, many] if cat else "what's that about %s?|i heard %s. what's in it for me?" % [many, many]
			f.feel("it heard you talk with %s" % f.their_name(), {"interest": 0.08, "them.curiosity": 0.06}, "I heard %s and %s talk about %s. I listened with one ear." % [f.your_name(), f.their_name(), many])
	if says == "":
		return
	_m.looks_at_you = 4.0
	var wait := _m._rng.randf_range(1.8, 3.6)
	if not _m._world.brain.is_there():
		_later(f.pick(says), tone, "nothing", about, wait, {"kind": "overheard"})
		return
	_m._world.brain.ask(_self(), "You are close by while the tall one talks with %s%s. The last words were: \"%s\". You put in one short remark of your own: at most 10 words, small letters." % [f.their_name(), " about " + many if many != "" else "", o.talking.now.says],
		{"type": "object", "properties": {"say": {"type": "string", "maxLength": 80}, "tone": {"type": "string", "enum": TONES}}, "required": ["say", "tone"]},
		func(answer: Dictionary) -> void:
			var mine := sayable(str(answer.get("say", "")))
			if _wait < 0.0 and not _asking:
				_later(mine if mine != "" else f.pick(says), answer.tone if answer.get("tone") in TONES else tone, "nothing", about, wait, {"kind": "overheard"}))


## An answer always comes out, however quiet it is otherwise. Returns what it said.
func speak(text: String, tone: String) -> String:
	var f := _f()
	text = f.pick(text) if text.contains("|") else text
	if not WithYou.can_be_said(text):
		text = sayable(text)
	if text == "":
		return ""
	f.it_said(text)
	lines.append(["it", text])
	lines = lines.slice(-14)
	is_speaking = true
	f.spoke.emit(text, tone)
	is_speaking = false
	return text


## You rubbed yourself out.
func forget() -> void:
	lines = []
	now.forget()
	_reply = {}
	_wait = -1.0


func _act_on(deed: String, about: String, how := "") -> void:
	if _m.smalltalk.does(deed):
		_m.smalltalk.do(deed, about)
	elif deed != "nothing" and deed != "":
		_m.smalltalk.last_deed = ""
		_m.deeds.do(_m.deeds.weigh(deed, about, how))


# --- Small things ----------------------------------------------------------------------------------

func is_busy() -> bool:
	return _wait >= 0.0 or _asking


## What it says by itself about what was agreed on or shown: [words, tone, what it wants to know].
func _own_words(meant: Dictionary) -> Array:
	if meant.has("shown"):
		return [_f().pick(meant.shown.says), meant.shown.tone, meant.shown.asks]
	var one: Dictionary = meant.ones[0]
	var it := _m.deeds.says(one)
	return [sayable(_f().pick(it[0])), it[1], one.ask]


## It saw what you hold.
func shown(says: String, tone: String, about: String, question: String) -> void:
	_later(says, tone, "nothing", about, 0.3, {"kind": "shown", "about": about, "ones": []}, question)


## "a whale, then a tower"
func _my_plans() -> String:
	var mine := _m.deeds.plans(false).filter(func(p: Dictionary) -> bool: return p.who == _m).map(func(p: Dictionary) -> String: return p.name)
	return sayable(", then ".join(PackedStringArray(mine.slice(0, 3)))) if not mine.is_empty() else ""
