class_name EBox
extends CanvasLayer
## A small box with an E in it, on whatever you could do something with right now: pick up a thing, meet one of the
## animals, sit down at the computer, open the notebook. This is the only place that decides what E does.

const SIDE := 44.0
const EDGE := 90.0              # it stays this far from the edges of the screen

var now := {}                   # {"kind", "at", "then"}, or nothing
var _box: SoftUi.Block
var _pop := 0.0
var _where := Vector2.ZERO

@onready var main: Node3D = get_parent()


func _ready() -> void:
	layer = 2
	process_priority = 60
	_box = SoftUi.Block.new(Vector2.ONE * SIDE, ["4c63a8", "7a5aac", "3f8aa8"], 4.0)
	_box.pivot_offset = Vector2.ONE * SIDE * 0.5
	_box.light_up(1.0)
	_box.there = 1.0
	add_child(_box)
	var l := SoftUi.label(_box, 20, 1.0)
	l.text = "E"
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func look() -> Dictionary:
	var journal: Node = main.get_node("Journal")
	if journal._open or not main.carrying.is_free():
		return {}
	var eye: Camera3D = main.player.camera
	for m: CatMind in main.world.minds():
		if not m._with_you.holds_out().is_empty(): # a present, right in front of you
			var at: Vector3 = m._hold.node.global_position + Vector3(0, 0.25, 0)
			if eye.global_position.distance_to(at) < 4.0 and (-eye.global_basis.z).dot((at - eye.global_position).normalized()) > 0.8:
				return {"kind": "gift", "at": at, "then": func() -> void: main.carrying.take_from(m)}
	var over: Dictionary = main.hands._over
	if not over.is_empty():
		var who: CatMind = over.who
		return {"kind": "animal", "at": who.cat.global_position + Vector3(0, 2.0, 0), "then": func() -> void: main.wheel.open(who)}
	var item: Dictionary = main.carrying.aimed()
	if World.is_handy(item):
		return {"kind": "thing", "at": World.middle_of(item), "then": func() -> void: main.carrying.pick_up(item)}
	var target: Dictionary = journal._target
	if target.has("computer") or target.has("notebook"):
		return {"kind": "place", "at": target.get("spot", Vector3.INF), "then": journal.open}
	return {}


## False if there was nothing to do.
func press() -> bool:
	var what := look()
	if what.is_empty():
		return false
	what.then.call()
	return true


func _process(delta: float) -> void:
	var was: String = now.get("kind", "")
	now = look() if main.world.abilities.run_of("you") == null else {}
	_pop = move_toward(_pop, 0.0 if now.is_empty() else 1.0, delta * 7.0)
	_box.visible = _pop > 0.0 and not main.panel.visible and not main.player.seated
	_box.scale = Vector2.ONE * (0.4 + 0.6 * _pop + 0.18 * sin(_pop * PI))
	_box.modulate.a = _pop
	if now.is_empty():
		return
	var eye: Camera3D = main.player.camera
	var wide := get_viewport().get_visible_rect().size
	var to := wide * 0.5
	if now.at.is_finite() and not eye.is_position_behind(now.at):
		to = eye.unproject_position(now.at)
	to = to.clamp(Vector2.ONE * EDGE, wide - Vector2(EDGE, EDGE + 60.0))
	_where = to if was != now.kind else _where.lerp(to, 1.0 - exp(-18.0 * delta))
	_box.position = (_where - Vector2.ONE * SIDE * 0.5).round()
