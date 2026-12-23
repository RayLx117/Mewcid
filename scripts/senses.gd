class_name Senses
extends RefCounted
## What the cat notices about you, and only when it could really see you.

const REACH := 10.0

var sees := false
var distance := 99.0
var unseen := 0.0      # seconds since it last saw you
var unheard := 0.0     # seconds since it last saw or heard you: steps close behind it, blocks being put down
var clicks := false    # you are making something, and that makes a noise
var startled := false   # just now, and it is a nice surprise
var wants_to_chase := false # you ran around it, and it wants to run, too
var looks_back := false # you look at it for a while
var came_back := false  # after a while, and it wants to come and see you
var looked_at := ""     # one of its things you just looked at for a long time
var approach := 0.0    # how fast you are coming closer, metres per second

var _feelings: Feelings
var _last := Vector2.INF
var _calm_time := 0.0
var _watch_time := 0.0
var _look_time := 0.0
var _look_at := -1
var _romp := 0.0
var _adored := 0.0
var _quiet := {}       # cause: seconds until it may be felt again


func _init(feelings: Feelings) -> void:
	_feelings = feelings


func ready_for(cause: String, wait: float) -> bool:
	if _quiet.get(cause, 0.0) > 0.0:
		return false
	_quiet[cause] = wait
	return true


## Call a few times a second. working: it is busy making something.
func notice(delta: float, cat: Node3D, player: Node3D, items: Array[Dictionary], working: bool, with_physics: bool) -> void:
	startled = false
	for cause: String in _quiet:
		_quiet[cause] -= delta
	var here := Vector2(cat.position.x, cat.position.z)
	var there := Vector2(player.position.x, player.position.z)
	var was := distance
	distance = here.distance_to(there)
	var speed := 0.0 if not _last.is_finite() else there.distance_to(_last) / delta
	_last = there
	approach = clampf((was - distance) / delta, -8.0, 8.0) if speed < 9.0 else 0.0
	var before := unseen
	unheard += delta
	if not _feelings.asleep and speed < 9.0 and (distance < 2.5 or (distance < 7.0 and speed > 0.4) or (clicks and distance < 15.0)):
		unheard = 0.0
	sees = not _feelings.asleep and _can_see(cat, player, with_physics)
	if not sees:
		unseen += delta
		_calm_time = 0.0
		_watch_time = 0.0
		if unseen > 180.0:
			_feelings.you.missing = clampf(_feelings.you.missing + delta * 0.0004 * _feelings.you.warmth, 0.0, 1.0)
		return
	unseen = 0.0
	unheard = 0.0
	var who := _feelings.your_name()
	if before > 240.0 and ready_for("back", 200.0):
		came_back = true
		var glad: float = 0.1 + 0.4 * _feelings.you.warmth + 0.3 * _feelings.you.missing
		_feelings.feel("you came back into view", {"company": glad, "joy": glad * 0.6}, "I see %s again.|There's %s.|%s is back." % [who, who, _first(who)])
		if not working: # when it's absorbed in something, you can wait
			_feelings.say("oh. you're back.|there you are.", "happy" if glad > 0.35 else "plain", glad)
		_feelings.you.missing *= 0.3
	if speed > 4.0 and speed < 9.0 and approach > 3.0 and distance < 3.8 and ready_for("rush", 25.0):
		startled = true # in a good way: somebody is in a hurry to get to it
		_feelings.say("oh! hi!|you're fast!|wheee." if before < 240.0 else "you're here!", "happy" if _feelings.you.hurt < 0.5 else "surprise", 1.0)
		_feelings.feel("you ran straight to it", {"joy": 0.12, "interest": 0.1, "company": 0.1, "you.warmth": 0.01}, _first(who) + " ran. To me. All that way.")
	_notice_romping(delta, speed, who)
	# Staying close without a fuss is the slow way to its heart.
	if distance < 5.0 and speed < 1.2:
		_calm_time += delta
		if _calm_time > 30.0:
			_calm_time = 0.0
			_feelings.feel("you stayed near, quietly", {"company": 0.16, "you.trust": 0.007, "you.warmth": 0.012, "calm": 0.05})
	var facing := -Vector2(player.global_basis.z.x, player.global_basis.z.z).normalized()
	if working and distance < 6.5 and facing.dot((here - there).normalized()) > 0.93:
		_watch_time += delta
		if _watch_time > 12.0 and ready_for("watched", 240.0):
			if _feelings.who.open + _feelings.you.trust > -0.2:
				_feelings.feel("you watched it work", {"pride": 0.22, "company": 0.15, "you.warmth": 0.03}, _first(who) + " is watching me work. I'll make it good.|I like it when " + who + " watches.")
			else:
				_feelings.feel("you watched it work", {"you.curiosity": 0.15, "company": 0.08, "you.warmth": 0.01}, _first(who) + " looked while I was in the middle of it. It isn't done. I wanted it to be done.")
				_feelings.say("don't look yet.|it's not done. almost.", "happy", 1.0)
	else:
		_watch_time = 0.0
	if not working:
		_notice_adoring(delta, facing, (here - there).normalized(), speed)
	_notice_looking(delta, there, facing, items, who)


## You race around it. That can only be a game.
func _notice_romping(delta: float, speed: float, who: String) -> void:
	_romp = _romp + delta if speed > 3.0 and speed < 14.0 and distance < 7.0 else maxf(_romp - delta * 2.0, 0.0)
	if _romp > 2.5 and ready_for("romping", 40.0):
		_romp = 0.0
		wants_to_chase = true
		_feelings.feel("you raced around it", {"joy": 0.2, "interest": 0.12, "company": 0.15, "you.warmth": 0.02}, "%s ran circles around me. My paws wanted to run, too." % _first(who))
		_feelings.say("are we playing?|you're fast. wait!|again! again!", "happy", 1.0)


## You stand there and look at it. It looks back.
func _notice_adoring(delta: float, facing: Vector2, to_it: Vector2, speed: float) -> void:
	_adored = _adored + delta if distance < 4.5 and speed < 1.5 and facing.dot(to_it) > 0.93 else 0.0
	if _adored > 2.5 and ready_for("you look at it", 35.0):
		_adored = 0.0
		looks_back = true
		_feelings.feel("you looked at it", {"company": 0.08, "joy": 0.04, "you.warmth": 0.012}, "")


## Which of its things you are standing in front of and looking at.
func _notice_looking(delta: float, there: Vector2, facing: Vector2, items: Array[Dictionary], who: String) -> void:
	var best := -1
	var near := 4.5
	for i in items.size():
		var to := Vector2(items[i].at[0], items[i].at[1]) - there
		if to.length() < near and facing.dot(to.normalized()) > 0.94:
			near = to.length()
			best = i
	if best != _look_at or best < 0:
		_look_at = best
		_look_time = 0.0
		return
	_look_time += delta
	if _look_time > 6.0 and ready_for("look%d" % best, 400.0):
		var item := items[best]
		var name := World.name_of(item)
		if item.fondness < 0.25:
			_feelings.say("not that one. it came out wrong.|please don't look at that. look at the other one.", "sad", 0.8)
		elif item.fondness > 0.55 and Cards.fact_of(name) != "":
			# It loves this, so it has to tell you. Then it's done talking.
			_feelings.say(Cards.fact_of(name), "idea", 0.55 + 0.35 * item.fondness)
		item.fondness = minf(item.fondness + 0.12, 1.0)
		item.care = minf(item.care + 0.25, 1.0)
		looked_at = name if item.has("recipe") else ""
		_feelings.feel("you looked at %s for a long time" % Feelings.the(name), {"pride": 0.2, "you.warmth": 0.03, "you.curiosity": 0.25, "you.gratitude": 0.2},
				"%s looked at %s for a long time." % [_first(who), Feelings.the(name)])
		if item.has("recipe"):
			_feelings.subjects[name].interest = minf(_feelings.subjects[name].interest + 0.2, 1.0) if _feelings.subjects.has(name) else 0.5
			_feelings.ask("What does %s see in %s?" % [who, Feelings.the(name)], "you:" + name)


static func _first(text: String) -> String:
	return text[0].to_upper() + text.substr(1)


func _can_see(cat: Node3D, player: Node3D, with_physics: bool) -> bool:
	if distance > REACH:
		return false
	var to := player.position - cat.position
	var ahead := -cat.global_basis.z
	if distance > 2.0 and Vector2(ahead.x, ahead.z).normalized().dot(Vector2(to.x, to.z).normalized()) < -0.25:
		return false
	if not with_physics:
		return true
	var ray := PhysicsRayQueryParameters3D.create(cat.position + Vector3(0, 1.6, 0), player.position + Vector3(0, 1.5, 0), 1)
	return cat.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## "Owls of the north" has the word owl in it. "Bowls" doesn't.
static func has_word(text: String, word: String) -> bool:
	return word.length() > 2 and RegEx.create_from_string("(?i)\\b" + _escaped(word) + "(?:s|es)?\\b").search(text) != null


static func _escaped(word: String) -> String:
	return RegEx.create_from_string("[^\\w ]").sub(word, ".", true)
