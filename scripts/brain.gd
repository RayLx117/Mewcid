class_name Brain
extends Node
## A small thinking model that runs on this computer. No account, no key, nothing is sent anywhere.
## There is one, and everyone who lives here thinks with it, each as itself: who they are, how they
## feel and what they've seen goes in with every question.
##
## It is only ever asked to choose. The answer has to fit a form, and whoever asked still checks it.
## When there is no model (still coming, or this copy doesn't have the addon) they go by instinct.

const MODELS := {
	"small": "hf://NobodyWho/Qwen_Qwen3.5-0.8B-GGUF/Qwen_Qwen3.5-0.8B-Q4_K_M-vendor-sampling.gguf",
	"medium": "hf://NobodyWho/Qwen_Qwen3.5-2B-GGUF/Qwen_Qwen3.5-2B-Q4_K_M-vendor-sampling.gguf",
}
const PATIENCE := 40.0
## Nothing it wasn't asked, and no blanks in between: it can fall into writing only those, until there is no room left.
const TIGHT := {"additionalProperties": false, "x-guidance": {"whitespace_flexible": false}}
const HEAT := 0.6        # 0 says the same every time, 1 says anything
const ROOM := 4096       # how much it can keep in mind for one question

## Automatic checks answer for it: func(who, asked) -> Dictionary.
static var pretend: Callable

var on := true
var size := "medium"
var state := "asleep"    # asleep, waking, awake, none
var last_took := 0.0
var asked := 0           # and how often something came of it, for whoever looks after the game
var answered := 0
var last_said := ""

var _model: Object
var _chat: Object
var _waiting: Array = []
var _busy := false
var _turn := 0


static func exists() -> bool:
	return ClassDB.class_exists("NobodyWhoModel") and DisplayServer.get_name() != "headless"


func is_there() -> bool:
	return on and (pretend.is_valid() or state == "awake")


## Who is thinking. The same model thinks for everyone, so this is where they differ.
const SELF := {
	"cat": "You are a small rainbow cat who lives in a quiet world made of soft blocks. In the middle stands a computer with the real internet. You are often in your own world, honest, easily absorbed by one odd detail. You adore the tall one who visits, you just say it in few words.",
	"raccoon": "You are a small raccoon in many colors who lives in a quiet world made of soft blocks, together with a cat. In the middle stands a computer with the real internet. You are quick, curious with your hands, a bit cheeky, and you love finding things. You adore the tall one who visits, and tease them.",
}

static func who(f: Feelings, kind: String, doing: String) -> String:
	var w := PackedStringArray([SELF[kind]])
	for row: Array in [["open", "You love strange new things.", "You like what you already know."], ["bold", "You are bold.", "You are careful."], ["patient", "You stay with one thing for long.", "You get bored quickly."], ["playful", "You love games and puzzles.", "You take things seriously."], ["tidy", "You like order.", "You like a mess."]]:
		var v: float = f.who[row[0]]
		if absf(v) > 0.2:
			w.append(row[1] if v > 0.0 else row[2])
	w.append("Right now you feel %s." % f.mood())
	var likes: Array = f.subjects.keys()
	likes.sort_custom(func(a: String, b: String) -> bool: return f.subjects[a].interest > f.subjects[b].interest)
	if not likes.is_empty():
		w.append("On your mind lately: %s." % ", ".join(PackedStringArray(likes.slice(0, 5))))
	if f.into != "":
		w.append("Your special interest is %s.%s" % [Feelings.plural(f.into), " You know: \"%s\"" % f.into_says if f.into_says != "" else ""])
	if f.obsession != "" and f.obsession != f.into:
		w.append("You can't stop thinking about %s." % Feelings.plural(f.obsession))
	w.append(doing)
	return " ".join(w)


## In words, for the menu.
func how_it_is() -> String:
	match state:
		"waking": return "waking up (the first time it downloads its model, over 1 GB)"
		"awake": return "awake, last thought took %.1f s" % last_took if last_took > 0.0 else "awake"
		"none": return "didn't wake up, they go by instinct"
	return "asleep" if exists() else "not in this copy, they go by instinct"


func wake() -> void:
	if not on or state != "asleep" or not exists():
		return
	state = "waking"
	_model = await ClassDB.class_call_static("NobodyWhoModel", "create", MODELS[size], {"use_gpu": true})
	if _model:
		_chat = await ClassDB.class_call_static("NobodyWhoChat", "create", _model, {"n_ctx": ROOM, "template_variables": {"enable_thinking": false}})
	state = "awake" if _chat else "none"


func sleep() -> void:
	_chat = null
	_model = null
	if state == "awake" or state == "none":
		state = "asleep"


## who: a system prompt. asked: the question. form: a JSON schema for the answer.
## done gets a Dictionary, empty if no answer came.
## first: somebody is waiting for this one.
func ask(who: String, asked: String, form: Dictionary, done: Callable, first := false) -> void:
	if pretend.is_valid():
		done.call(pretend.call(who, asked))
		return
	if state != "awake" or not on or _waiting.size() > 3:
		done.call({})
		return
	if first:
		_waiting.push_front([who, asked, form, done])
	else:
		_waiting.append([who, asked, form, done])


func _process(_delta: float) -> void:
	if _busy or _waiting.is_empty():
		return
	_busy = true
	var row: Array = _waiting.pop_front()
	_think(row)


## How it picks its words: near what it finds most likely, with a little luck, and only what fits the form. The add-on's own
## way for forms draws so wildly that a small model ends in commas and blanks.
func _calm(form: Dictionary) -> Object:
	var schema := JSON.stringify(form.merged(TIGHT))
	var how: Object = ClassDB.instantiate("NobodyWhoSamplerBuilder")
	var fits: Variant = how.call("json_schema", schema) if how else null
	if not fits is Object:
		return ClassDB.class_call_static("NobodyWhoSamplerPresets", "constrain_with_json_schema", schema)
	return fits.call("top_k", 40).call("top_p", 0.9, 1).call("temperature", HEAT).call("seed", randi() & 0x7fffffff).call("dist")


func _think(row: Array) -> void:
	_turn += 1
	var turn := _turn
	var started := Time.get_ticks_msec()
	get_tree().create_timer(PATIENCE).timeout.connect(func() -> void:
		if _busy and _turn == turn and _chat:
			_chat.call("stop_generation"))
	# Everything the add-on does takes a moment, this too. Whoever doesn't wait for it gets nothing.
	var stream: Object = await _chat.call("complete", [{"role": "system", "content": row[0]}, {"role": "user", "content": row[1]}],
		{"sampler": _calm(row[2])})
	var said: Variant = await stream.call("completed") if stream else null
	asked += 1
	answered += int(said is String and JSON.parse_string(said) is Dictionary)
	last_said = str(said).left(160)
	last_took = (Time.get_ticks_msec() - started) * 0.001
	_busy = false
	var answer: Variant = JSON.parse_string(said) if said is String else null
	if row[3].is_valid():
		row[3].call(answer if answer is Dictionary else {})
