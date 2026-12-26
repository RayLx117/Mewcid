class_name Hosting
extends RefCounted
## What an animal does when a small visitor comes by, see visitors.gd: it goes there, looks at it for a while, and
## wonders where it came from. That is something it can look up.

const KINDS := ["host"]
const STATES := ["host"]
const GOING := ["host_go"]

var hosted := 0

var _m: CatMind
var _guest: Visitors.Visitor
var _heard: Visitors.Visitor   # the last one it noticed from the computer
var _glance := 0.0


func _init(mind: CatMind) -> void:
	_m = mind


func _there() -> bool:
	return is_instance_valid(_guest) and _guest.where != "leave"


func wish(w: Dictionary) -> void:
	var f := _m.feelings
	var v := _m._world.visitors.for_whom(_m.whose, _m._here(), 55.0)
	if v:
		# Somebody who doesn't talk is easier than somebody who does.
		var often: int = _m._world.visitors.book.get(v.about, {}).get("met", {}).get(_m.whose, 0)
		w.host = 22.0 / (1.0 + 0.35 * mini(often, 12)) * clampf(0.5 + 0.5 * f.now.interest + 0.4 * f.who.open - 0.4 * maxf(-f.now.safety, 0.0), 0.1, 1.5)


## In the middle of its work: that can wait, a visitor can't.
func tempted() -> bool:
	var w := {}
	wish(w)
	return w.has("host") and _m._rng.randf() < w.host / 25.0 and start()


func start() -> bool:
	_guest = _m._world.visitors.for_whom(_m.whose, _m._here(), 60.0)
	if _guest == null:
		return false
	_m.doing = "host_go"
	_m._go(_spot())
	return true


func _spot() -> Vector2:
	return _m._world.ground.nearest_free(_guest.here() + (_m._here() - _guest.here()).normalized() * 1.7)


func next(doing: String) -> void:
	if doing == "host_go":
		if not _there():
			_m._rest()
		elif _guest.here().distance_to(_m._here()) > 3.5: # it went on
			_m._go(_spot())
		else:
			_guest.pause = maxf(_guest.pause, 9.0)
			_m._be("host", _m._rng.randf_range(6.0, 12.0))
		return
	if is_instance_valid(_guest):
		_met()
	_m._rest()


func _met() -> void:
	hosted += 1
	var f := _m.feelings
	var times := _m._world.visitors.met(_guest, _m.whose)
	var name := _guest.about
	var s := f._meet(name)
	s.interest = minf(s.interest + 0.15, 1.0)
	var note := "A small %s came by. I didn't make it. It looked at everything and I looked at it." % name
	if _guest.from != "":
		note = "A small %s came by, because somebody saw one: %s. I didn't know that was a place." % [name, _guest.from]
		if times == 1 or _m._rng.randf() < 0.6:
			_m._world.wonder_about = _guest.from
	if times == 2:
		note = "The small %s was here again. Or another one. I didn't ask." % name
	elif times > 2:
		# By now it only writes down the round numbers.
		note = "The small %s, for the third time. I moved over a bit, so it can see better." % name if times == 3 else ("The small %s came for the %dth time. I think it knows the way now." % [name, times] if times % 10 == 0 else "")
	f.feel("a small visitor came by", {"joy": 0.2, "company": 0.22, "interest": 0.2, "calm": 0.05}, note)
	if times < 4 or _m._rng.randf() < 0.3:
		f.say("oh, hello! who are you?|hi there, little one!" if times == 1 else "oh, you're back! hi!|hey, it's you again!", "happy", 0.6)
	_m.cat.hop = 0.6


func tick(delta: float) -> void:
	_glance = maxf(_glance - delta, 0.0)
	if _m.doing == "sleep":
		return
	if _m.doing == "tap" and _m._desk and _m._try == null: # a page is still there tomorrow, somebody small isn't
		var far := _m._world.visitors.for_whom(_m.whose, _m._here(), 55.0)
		if far and far != _heard:
			_heard = far
			var w := {}
			wish(w)
			if _m._rng.randf() < w.get("host", 0.0) / 18.0:
				_m._desk.make_room()
	var v := _m._world.visitors.for_whom(_m.whose, _m._here(), 13.0)
	if v and _guest != v and _m.senses.ready_for("guest " + v.about, 90.0):
		_guest = v
		_glance = 4.0
		_m.feelings.feel("somebody small is there", {"interest": 0.15})


## Where it looks, whatever else it is doing.
func look_at() -> Vector3:
	return _guest.position + Vector3(0, 0.4, 0) if is_instance_valid(_guest) and (_glance > 0.0 or _m.doing == "host") else Vector3.INF
