class_name Sharing
extends RefCounted
## You have hands, too. What it thinks when you pick up its things, put them somewhere, throw them, or hold one out.

const SEEN := 9.0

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
	var here := World.spot_of(item)
	if not _is_its(item) or not _sees(here):
		return
	var f := _f()
	var name := World.name_of(item)
	var love: float = item.get("fondness", 0.5)
	var sore: float = clampf(0.25 + 0.7 * love - 0.5 * f.you.trust - 0.4 * f.you.warmth + 0.5 * f.you.hurt - 0.2 * f.who.open, 0.0, 1.0)
	taken[int(item.id)] = {"at": here, "sore": sore, "name": name}
	if not _m.senses.ready_for("you took something", 6.0):
		return
	if sore > 0.4:
		_m.cat.hop = 0.6
		f.feel("you took %s" % Feelings.the(name), {"calm": -0.25 * sore, "safety": -0.1, "you.hurt": 0.09 * sore, "you.trust": -0.03 * sore}, "%s took %s. It got small in that hand. I didn't say they could." % [Senses._first(f.your_name()), Feelings.the(name)])
		f.say("hey. that's mine.|careful with that.|where are you going with it?", "scared" if f.who.bold < 0.0 else "angry", 0.72 + 0.3 * sore)
	else:
		f.feel("you picked up %s" % Feelings.the(name), {"interest": 0.12, "you.curiosity": 0.06}, "%s is holding %s. That's all right. I want to see where it goes." % [Senses._first(f.your_name()), Feelings.the(name)])


func you_put(item: Dictionary) -> void:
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
	elif not was.is_empty():
		var tidy: float = f.who.tidy
		f.feel("%s stands somewhere else now" % Feelings.the(name), {"calm": -0.1 * maxf(tidy, 0.0), "interest": 0.15}, "%s moved %s. It looks different from here. I'll think about it." % [Senses._first(f.your_name()), Feelings.the(name)])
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
		f.feel("you threw %s" % Feelings.the(name), {"calm": -0.2, "joy": -0.1, "you.hurt": 0.08, "you.trust": -0.03}, "%s threw %s. I made that. By paw." % [Senses._first(f.your_name()), Feelings.the(name)])
		f.say("i made that.|don't throw it.", "sad", 0.9)


func you_hit_it(item: Dictionary, hard: float) -> void:
	var f := _f()
	_m.cat.hop = 1.0
	if _m.doing == "sleep":
		_m._wake_up()
	if f.who.playful > 0.3 and f.you.trust > 0.3 and hard < 0.8:
		f.feel("something bounced off it", {"joy": 0.12, "calm": -0.05}, "%s bounced off me. I think that was a game." % Feelings.The(World.name_of(item)))
		f.say("ha.|missed. almost.", "happy", 0.95)
		return
	f.feel("something hit it", {"safety": -0.5 * minf(hard, 1.2), "calm": -0.2, "you.trust": -0.05, "you.hurt": 0.1}, "%s hit me with %s. I don't know why." % [Senses._first(f.your_name()), Feelings.a(World.name_of(item))])
	f.say("ow.|hey!|that hit me.", "surprise", 1.0)


## You hold something out. Would it take that now?
func takes(item: Dictionary) -> bool:
	var f := _f()
	if _m.doing == "sleep" or f.asleep:
		return false
	if not _m.is_free_for_you():
		_m.talking.speak("my paws are full.|in a minute.|put it down. i'll look later.", "plain")
		return false
	if item.type == "furniture":
		_m.talking.speak("put it where you like it.|i have nowhere to carry that." if _m.whose == "cat" else "that's furniture. i have standards.|you carry that. i'll watch.", "plain")
		return false
	if f.you.hurt > 0.55 and not _is_its(item):
		_m.talking.speak("i don't want it.|no.", "plain")
		return false
	return true


## It has it now, holds it up, and carries it to where it should be. from: your hand.
func receive(item: Dictionary, from: Transform3D) -> void:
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
	var love: float = f.subjects[name].interest if f.subjects.has(name) else 0.35
	if back:
		taken.clear()
		f.feel("you gave %s back" % Feelings.the(name), {"calm": 0.2, "joy": 0.12, "you.trust": 0.05, "you.hurt": -0.12}, "%s gave me %s back. It was warm from the hand." % [Senses._first(f.your_name()), Feelings.the(name)])
		_m.talking.speak("mine. thank you.|there it is.|you kept it safe." if _m.whose == "cat" else "ha. mine again.|i knew you had it.", "happy")
		return
	f.feel("you gave it %s" % Feelings.a(name), {"joy": 0.18 + 0.25 * love, "company": 0.2, "interest": 0.2, "you.warmth": 0.05, "you.gratitude": 0.25}, "%s gave me %s. In my paws. I'm going to find the right place for it." % [Senses._first(f.your_name()), Feelings.a(name)])
	if World.maker_of(item) == "you":
		_m.talking.speak("you made this. for me?|i'll keep it.|it's a bit crooked. i like it.", "happy")
	elif love > 0.6:
		_m.talking.speak("%s. you know me.|oh. %s." % [Feelings.a(name), Feelings.a(name)], "idea")
	else:
		_m.talking.speak("for me?|okay. i'll keep it." if _m.whose == "cat" else "ooh. what's it worth?|for me? no take backs.", "happy")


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
