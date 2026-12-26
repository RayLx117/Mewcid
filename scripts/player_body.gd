class_name PlayerBody
extends Node3D
## Your own body, see figure.gd. You see your legs when you look down, your arms when they do something, and all of it in the floor or
## when you look at yourself from behind (third_view.gd). What you look like you choose with a new world, see mirror_room.gd.
## The creator can make something else of it, too.
##
## Whoever needs a hand asks for it with reach(), every frame. Left alone, the arms hang down and swing.

const LOOK := {"arms": "d4a578", "shirt": "e2d8c4", "pants": "3a63b2", "shoes": "17161d"} # what the creator may color
const SLOTS := {"arms": "skin", "shirt": "top", "pants": "legs", "shoes": "shoes"}
const PLACES := ["hand", "foot", "head", "back"]
const MOST := 40
const EYES := 1.5

var speed := 0.0
var air := 0.0                # how far above the ground, 0 to 1
var look := {}                # who you are, see looks.gd
var colors := LOOK.duplicate()
var wears: Array = []         # {"where", "spot", "size", "color"}: whatever else you have on
var outside := false          # you see yourself from outside now

var figure := Figure.new()
var _want := [{}, {}]         # what each hand should do now
var _tuck := 0.0
var _faces := 0.0             # which way you stand, seen from outside: you can walk around yourself while you do nothing


func _ready() -> void:
	process_priority = 50 # when everybody has said where the hands should be
	add_child(figure)
	figure.from_inside(true)
	if look.is_empty():
		look = Looks.plain()
	build()


static func is_sound(w: Variant) -> bool:
	return w is Dictionary and PLACES.has(w.get("where")) and w.get("color") is String and w.color.is_valid_html_color() \
			and ["spot", "size"].all(func(k: String) -> bool: return w.get(k) is Array and w[k].size() == 3 and w[k].all(func(v: Variant) -> bool: return v is float and absf(v) <= 1.5)) \
			and w.size.all(func(v: float) -> bool: return v >= 0.01)


## You, the way you chose, with whatever the creator changed about it.
func worn() -> Dictionary:
	var now := look.duplicate(true)
	for part: String in LOOK:
		if colors[part] != LOOK[part]:
			var slots: Array = [SLOTS[part]] if part != "arms" else ["skin"] + Looks.AS_SKIN.filter(func(s: String) -> bool: return look.parts[s].colors[0] == look.parts.skin.colors[0])
			for slot: String in slots:
				now.parts[slot].colors[0] = colors[part]
	return now


func build() -> void:
	figure.wears = wears.duplicate(true)
	figure.put_on(worn())
	(get_parent() as Player).stands_tall(clampf(figure.m.neck + CutOut.head_of(figure.look).at.y * 0.97, 1.0, 2.15))


func turn_into(who: Dictionary) -> void:
	look = who.duplicate(true)
	colors = LOOK.duplicate()
	build()


## This hand (0 left, 1 right) should be there, for this frame. turned: fingers to -Z, the back of the hand up.
## grip: 0 is flat, 1 is a fist. loose: it's only held like that. From outside it goes with your body then, not with where you look.
func reach(which: int, at: Vector3, turned: Basis, grip := 0.2, quick := 13.0, loose := false) -> void:
	_want[which] = {"at": at, "turned": turned.orthonormalized(), "grip": grip, "quick": quick, "loose": loose}


func hand(which: int) -> Transform3D:
	return figure.hands[which]


## From where your hands know where they are: your eyes, or your head if you see it from outside.
func eyes() -> Transform3D:
	if not outside:
		return (get_parent() as Player).camera.global_transform.orthonormalized()
	return Transform3D(Basis(Vector3.UP, _faces), (get_parent() as Player).camera.global_position)


func see_from_outside(on: bool) -> void:
	if outside == on:
		return
	outside = on
	figure.from_inside(not on)
	_faces = (get_parent() as Player).rotation.y


func _process(delta: float) -> void:
	var player := get_parent() as Player
	_tuck = lerpf(_tuck, 1.0 if air > 0.05 else 0.0, 1.0 - exp(-9.0 * delta))
	if not is_visible_in_tree():
		_want = [{}, {}]
		return
	var way := Vector2(player.velocity.x, player.velocity.z)
	var ahead := player.rotation.y
	if not outside:
		_faces = ahead
	else:
		var to := _faces
		var tight: bool = _want.any(func(w: Dictionary) -> bool: return not w.is_empty() and not w.loose)
		if tight:
			to = ahead # you do something over there
		elif way.length() > 0.4:
			to = atan2(-way.x, -way.y)
		_faces = lerp_angle(_faces, to, 1.0 - exp(-11.0 * delta))
	figure.rotation.y = wrapf(_faces - ahead, -PI, PI)
	figure.position = Vector3.ZERO if outside else Vector3(0, 0, 0.1) # you'd look into your own collar
	figure.speed = speed
	figure.backward = not outside and way.length() > 0.4 and way.dot(Vector2(-sin(ahead), -cos(ahead))) < -0.2
	figure.tuck = _tuck
	figure.nod = player.pitch if absf(wrapf(ahead - _faces, -PI, PI)) < 1.6 else 0.0
	figure.aside = clampf(wrapf(ahead - _faces, -PI, PI), -1.0, 1.0) if outside and absf(wrapf(ahead - _faces, -PI, PI)) < 1.9 else 0.0
	var see := player.camera.global_transform.orthonormalized()
	var mine := eyes()
	var here := figure.global_transform.affine_inverse()
	for i in 2:
		var w: Dictionary = _want[i]
		_want[i] = {}
		if w.is_empty():
			continue
		var there := Transform3D(w.turned, w.at)
		if outside and w.loose:
			there = mine * (see.affine_inverse() * there)
		there = here * there
		figure.want[i] = {"at": there.origin, "turned": there.basis, "grip": w.grip, "quick": w.quick}
	figure.pose(delta, player.stride())
