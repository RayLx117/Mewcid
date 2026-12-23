class_name Sharing
extends RefCounted
## You have hands, too. What it thinks when you pick up its things, put them somewhere, throw them, or hold one out.
##
## This is what can make it cross with you: you take what it loves from right under its nose, or what it only just made or
## put there, or you do that again and again. It says so, louder each time, and then it stays cross for a while. Putting
## the thing back helps, and so do a present, a hand on its fur and "sorry". It never stops liking you over that.

const SEEN := 9.0
const JUST := 150.0            # seconds that something counts as "just now"
const CROSS := 300.0           # seconds until it has forgotten being cross, if you do nothing about it

var mad := 0.0                 # 0 to 1: cross with you
var mad_about := ""            # the thing it is about
var messes := 0.0              # how much you got into its things lately
var _fresh := {}               # id -> age: what it had in its own paws last
var taken := {}                # id -> {"at", "sore"}: what it saw you take
var _m: CatMind


func _init(mind: CatMind) -> void:
	_m = mind


func _f() -> Feelings:
	return _m.feelings


func _sees(p: Vector2) -> bool:
	return not _f().asleep and _m.doing != "sleep" and (_m._here().distance_to(p) < 5.0 or (_m.senses.sees and _m._here().distance_to(p) < SEEN))


func _is_its(item: Dictionary) -> bool:
	return item.get("held", World.maker_of(item)) == _m.whose


## Called before it's gone.
func you_took(item: Dictionary) -> void:
	_m.lets_go_of(item)
	var had: float = _f().age - _fresh.get(int(item.id), -1e6)
	var here := World.spot_of(item)
	if not _is_its(item) or not _sees(here):
		return
	var f := _f()
	var name := World.name_of(item)
	var love: float = item.get("fondness", 0.5)
	var near := clampf(1.0 - _m._here().distance_to(here) / 7.0, 0.0, 1.0)
	var just := clampf(1.0 - had / JUST, 0.0, 1.0)
	var gift: bool = item.get("gift", false)
	messes = minf(messes + 0.3, 1.5)
	# Its bond with you makes it forgive sooner. It doesn't make the thing yours.
	var sore := clampf(0.3 * love + 0.25 * near * love + 0.45 * just + 0.35 * maxf(messes - 0.3, 0.0) + 0.15 * f.who.tidy - 0.2 * f.who.kind - 0.15 * f.you.warmth - (0.0 if gift else 0.05), 0.0, 1.0)
	taken[int(item.id)] = {"at": here, "sore": sore, "name": name}
	if not _m.senses.ready_for("you took something", 3.0):
		return
	var who := Senses._first(f.your_name())
	if sore < 0.35:
		f.feel("you picked up %s" % Feelings.the(name), {"interest": 0.12, "you.curiosity": 0.06}, "%s is holding %s. That's all right. I want to see where it goes." % [who, Feelings.the(name)])
		if near > 0.3 and _m.senses.ready_for("said you may hold it", 60.0):
			f.say("you can hold it. careful.|that's my %s. do you like it?" % name if _m.whose == "cat" else "nice, isn't it? don't drop it.|look, don't lick.", "happy", 1.0)
		return
	_gets_mad(0.55 * sore + 0.25 * mad, name)
	_m.cat.hop = 0.6
	_m.looks_at_you = 8.0
	f.feel("you took %s" % Feelings.the(name), {"calm": -0.25 * sore, "you.hurt": 0.03 * sore}, ("%s took %s. I had only just put it there." if just > 0.4 else "%s took %s. It got small in that hand. I didn't say they could.") % [who, Feelings.the(name)])
	var says := "hey. that's mine.|careful with that. it's mine.|where are you going with it?"
	if mad > 0.6:
		says = "no. put it back. now.|i'm mad at you. you keep taking my things." if _m.whose == "cat" else "thief! i know thieves. i am one.|that's it. i'm counting my things now."
	elif just > 0.4:
		says = "i just put that there!|i was using that.|hey. i only just made that."
	elif messes > 0.7:
		says = "not that one, too.|again? put it back, please.|you have so many of my things." if _m.whose == "cat" else "again? i have a list, you know.|the paws. off."
	f.say(says, "angry", 1.0)


func _gets_mad(by: float, about: String) -> void:
	mad = clampf(mad + by, 0.0, 1.0)
	mad_about = about


## You did something about it.
func makes_up(by: float) -> void:
	var was := mad
	mad = maxf(mad - by, 0.0)
	if was > 0.35 and mad < 0.2:
		_f().feel("you two made up", {"calm": 0.2, "joy": 0.15, "company": 0.15, "you.warmth": 0.03, "you.trust": 0.02}, "I was mad at %s. Now I'm not. It went out like a light." % _f().your_name())
		_m.talking.speak("okay. i'm not mad anymore.|good. we're good." if _m.whose == "cat" else "fine. friends. but i'm watching my shelf.|okay. forgiven. come here.", "happy")


func tick(delta: float) -> void:
	mad = maxf(mad - delta / CROSS * (1.0 + _f().you.warmth), 0.0)
	messes = maxf(messes - delta / 240.0, 0.0)
	_m.cat.fed_up = smoothstep(0.35, 0.9, mad) # the tail tells
	for it: Dictionary in [_m.job, _m._hold.get("item", {})]:
		if it.has("id"):
			_fresh[int(it.id)] = _f().age
	if _fresh.size() > 30:
		for id: int in _fresh.keys():
			if _f().age - _fresh[id] > JUST:
				_fresh.erase(id)
	if mad > 0.75 and _m.is_free_for_you() and not _m.petting.is_on() and _m._around_player(6.0) and _m.senses.ready_for("turned its back", 90.0):
		_m._sulk()


func you_put(item: Dictionary) -> void:
	item.moved = "you"
	_m.showing.you_gave(item)
	var f := _f()
	var name := World.name_of(item)
	var spot := World.spot_of(item)
	var was: Dictionary = {}
	for id: int in taken:
		if taken[id].name == name:
			was = taken[id]
			taken.erase(id)
			break
	if not _sees(spot):
		return
	if not was.is_empty() and was.at.distance_to(spot) < 1.6:
		f.feel("you put %s back" % Feelings.the(name), {"calm": 0.12, "you.trust": 0.03, "you.hurt": -0.09 * was.sore}, "%s put %s back. Almost where it was." % [Senses._first(f.your_name()), Feelings.the(name)])
		messes = maxf(messes - 0.3, 0.0)
		if mad > 0.35:
			makes_up(0.8)
		elif was.sore > 0.35:
			_m.talking.speak("thank you.|yes. right there.", "happy")
	elif not was.is_empty():
		var tidy: float = f.who.tidy
		f.feel("%s stands somewhere else now" % Feelings.the(name), {"calm": -0.1 * maxf(tidy, 0.0), "interest": 0.15}, "%s moved %s. It looks different from here. I'll think about it." % [Senses._first(f.your_name()), Feelings.the(name)])
		if tidy > 0.1 and messes > 0.5 and _m.senses.ready_for("that isn't where it goes", 40.0):
			_gets_mad(0.25 * tidy, name)
			f.say("that's not where it goes.|it was in the right place before.", "angry", 1.0)
	elif World.maker_of(item) == "you" or not _is_its(item):
		f.feel("you put something down", {"interest": 0.06}, "")


func you_threw(item: Dictionary) -> void:
	var f := _f()
	if not _sees(CatMind._flat(_m._player.position)) or not _m.senses.ready_for("you threw something", 8.0):
		return
	var name := World.name_of(item)
	if f.who.playful + 0.5 * f.you.warmth > 0.25 and (not _is_its(item) or item.get("fondness", 0.5) < 0.7):
		_m.cat.hop = 0.8
		f.feel("you threw %s" % Feelings.the(name), {"joy": 0.2, "interest": 0.15, "you.warmth": 0.01}, "%s threw %s. It flew. I didn't know it could." % [Senses._first(f.your_name()), Feelings.the(name)])
		f.say("again.|it flies!|do that again.", "happy", 0.8)
	elif _is_its(item):
		f.feel("you threw %s" % Feelings.the(name), {"calm": -0.2, "joy": -0.1, "you.hurt": 0.05}, "%s threw %s. I made that. By paw." % [Senses._first(f.your_name()), Feelings.the(name)])
		_gets_mad(0.3 + 0.3 * item.get("fondness", 0.5), name)
		f.say("i made that!|don't throw it.", "angry" if mad > 0.5 else "sad", 1.0)


func you_hit_it(item: Dictionary, hard: float) -> void:
	var f := _f()
	_m.cat.hop = 1.0
	if _m.doing == "sleep":
		_m._wake_up()
	if f.who.playful > 0.3 and f.you.trust > 0.3 and hard < 0.8:
		f.feel("something bounced off it", {"joy": 0.12, "calm": -0.05}, "%s bounced off me. I think that was a game." % Feelings.The(World.name_of(item)))
		f.say("ha.|missed. almost.", "happy", 0.95)
		return
	f.feel("something hit it", {"calm": -0.25, "joy": -0.1, "you.hurt": 0.06}, "%s hit me with %s. I don't know why." % [Senses._first(f.your_name()), Feelings.a(World.name_of(item))])
	_gets_mad(0.3 * minf(hard, 1.2) + 0.1, "that")
	f.say("ow.|hey!|that hit me.", "surprise" if mad < 0.5 else "angry", 1.0)


## You hold something out. Would it take that now?
func takes(item: Dictionary) -> bool:
	var f := _f()
	if _m.doing == "sleep" or f.asleep:
		return false
	if not _m.is_free_for_you():
		_m.talking.speak("my paws are full.|in a minute.|put it down. i'll look later.", "plain")
		return false
	if item.type == "plan":
		var big := item.has("next")
		if _m.whose == "cat" and big and _m._world.friend == null:
			_m.talking.speak("that's bigger than me. a lot.|i can't lift a house.", "plain")
			return false
		if (_m._world.buildings.requests.size() > 4) if big or _m.whose == "raccoon" else _m._presents.size() >= 5:
			_m.talking.speak("i still have to do the others first.|the pile is high enough. later.", "plain")
			return false
		return true
	if item.type == "furniture":
		_m.talking.speak("put it where you like it.|i have nowhere to carry that." if _m.whose == "cat" else "that's furniture. i have standards.|you carry that. i'll watch.", "plain")
		return false
	if f.you.hurt > 0.55 and not _is_its(item):
		_m.talking.speak("i don't want it.|no.", "plain")
		return false
	return true


## It has it now, holds it up, and carries it to where it should be. from: your hand.
func receive(item: Dictionary, from: Transform3D) -> void:
	if item.type == "plan":
		_take_plan(item, from)
		return
	var f := _f()
	var world := _m._world
	var name := World.name_of(item)
	var here := world.ground.nearest_free(_m._here())
	item.at = [here.x, here.y]
	world._take_in(item)
	item.lifted = true
	var node := world.spawn(item)
	node.global_transform = from
	node.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(node, "scale", Vector3.ONE, 0.6).from(from.basis.get_scale())
	var back := _is_its(item)
	item.erase("let_be")
	_m._stand_still()
	var to := _m._order.place(item, _m._not_on(), _m._rng)
	if to.is_empty():
		var spot := world.room_for(item, here)
		to = {"at": spot if spot.is_finite() else here, "turn": 0, "part": -1, "why": "", "new": false}
	_m._hold = {"item": item, "node": node, "to": to, "from": to.duplicate(), "swapped": false, "how": "given", "own": back}
	_m._be("lift", 2.2)
	_m.cat.hop = 0.5
	if _m.showing.is_waiting():
		_m.showing.you_gave(item)
		return
	var love: float = f.subjects[name].interest if f.subjects.has(name) else 0.35
	if back:
		taken.clear()
		messes = 0.0
		mad = 0.0
		f.feel("you gave %s back" % Feelings.the(name), {"calm": 0.2, "joy": 0.12, "you.trust": 0.05, "you.hurt": -0.12}, "%s gave me %s back. It was warm from the hand." % [Senses._first(f.your_name()), Feelings.the(name)])
		_m.talking.speak("mine. thank you.|there it is.|you kept it safe." if _m.whose == "cat" else "ha. mine again.|i knew you had it.", "happy")
		return
	mad = maxf(mad - 0.6, 0.0)
	f.feel("you gave it %s" % Feelings.a(name), {"joy": 0.18 + 0.25 * love, "company": 0.2, "interest": 0.2, "you.warmth": 0.05, "you.gratitude": 0.25}, "%s gave me %s. In my paws. I'm going to find the right place for it." % [Senses._first(f.your_name()), Feelings.a(name)])
	if World.maker_of(item) == "you":
		_m.talking.speak("you made this. for me?|i'll keep it.|it's a bit crooked. i like it.", "happy")
	elif love > 0.6:
		_m.talking.speak("%s. you know me.|oh. %s." % [Feelings.a(name), Feelings.a(name)], "idea")
	else:
		_m.talking.speak("for me?|okay. i'll keep it." if _m.whose == "cat" else "ooh. what's it worth?|for me? no take backs.", "happy")


## A plan of yours is something to do. The cat makes the small ones. Everything one could get lost in goes to the one with the helmet.
func _take_plan(item: Dictionary, from: Transform3D) -> void:
	var world := _m._world
	var f := _f()
	var name := World.name_of(item)
	var paper := PlanSheet.sheet(PlanSheet.drawn(item))
	world.add_child(paper)
	paper.global_transform = from
	var fly := paper.create_tween().set_parallel()
	fly.tween_property(paper, "global_position", _m.cat.global_position + Vector3(0, 0.5, 0), 0.5).set_trans(Tween.TRANS_SINE)
	fly.tween_property(paper, "scale", Vector3.ONE * 0.4, 0.5)
	fly.chain().tween_interval(0.8)
	fly.chain().tween_callback(paper.queue_free)
	_m._stand_still()
	_m.cat.hop = 0.6
	if _m.whose == "cat" and not item.has("next"):
		_m._got_present({"name": name, "kind": "shape", "got": {"recipe": item.recipe}})
		return
	var sheet := item
	if not sheet.has("next"): # he doesn't do small
		for how in [2, 1, 0]:
			sheet = PlanSheet.made("giant", item.recipe, name, how, int(item.seed) + 1)
			if not sheet.is_empty():
				break
	if sheet.is_empty():
		_m.talking.speak("this has no legs to stand on. i looked twice.", "plain")
		return
	world.buildings.requests.append({"for": Gate.cut(name, 40), "by": "you", "at": world.feelings_of("raccoon").age, "words": "", "building": "", "sheet": sheet})
	if _m.whose == "cat":
		f.feel("you gave it a plan", {"interest": 0.2, "company": 0.1, "you.warmth": 0.02}, "%s gave me a plan of %s. It's too big for my paws. I put it on his pile, right on top." % [Senses._first(f.your_name()), Feelings.a(name)])
		_m.talking.speak("that's a big one. i'll give it to him.|he does the big ones. i'll put it on his pile.", "happy")
	else:
		f.feel("you gave him a plan", {"interest": 0.35, "joy": 0.2, "pride": 0.1, "you.warmth": 0.05, "you.gratitude": 0.15}, "%s drew a plan. For me to build. %s. I checked the lines twice, they're straight." % [Senses._first(f.your_name()), Senses._first(Feelings.a(name))])
		_m.talking.speak("a real plan. with lines and everything.|%s. i'll build it. where's my helmet?|you draw, i build. deal." % Feelings.a(name) if item.has("next") else "%s? nice. but i'm making it BIG.|i like it. it's just too small. i'll fix that." % Feelings.a(name), "idea")


## It stands where it belongs now.
func put_away() -> void:
	var item: Dictionary = _m._hold.item
	if not _m._hold.get("own", false):
		item.held = _m.whose
		item.gift = true
		item.fondness = clampf(item.get("fondness", 0.5) + 0.25, 0.0, 1.0)
		item.care = 1.0
		item.here = "%s gave it to me." % Senses._first(_f().your_name())
	_m._update_name(_m._order.part(int(item.get("part", -1))))
	_m._hold = {}
	_m._rest()
