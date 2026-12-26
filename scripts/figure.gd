class_name Figure
extends Node3D
## Somebody like you, put together out of pieces in small cubes, see looks.gd and cut_out.gd. It walks, breathes, blinks and reaches for things.
## It's four soft things: legs, the rest of you and each arm, so your own eyes can leave out what they'd never see.

const GRAIN := 0.36
const BLINK := 0.13
const FACE := ["eyes", "mouth", "nose", "marks", "glasses", "beard"]
const ON_HEAD := ["ears", "hair", "hat"]


## One of the four. Which of its pieces belongs to which slot, it remembers itself.
class Half extends SoftThing:
	func put(at: Node3D, mesh: Mesh) -> MeshInstance3D:
		var mi := _add_mesh(at, Vector3.ZERO, mesh, BODY_LAYERS)
		mi.material_override.set_shader_parameter("cube_colors", true)
		mi.material_override.set_shader_parameter("seed", 3.0)
		mi.set_instance_shader_parameter("vivid", vivid)
		mi.set_instance_shader_parameter("thing_id", thing_id)
		if plain and not reflection_only:
			mi.layers = 1
		return mi

	func drop(mi: MeshInstance3D) -> void:
		_meshes.erase(mi)
		mi.queue_free()

	## Only in the floor, or everywhere.
	func only_in_the_floor(on: bool) -> void:
		if reflection_only == on:
			return
		reflection_only = on
		plain = false if on else plain
		for mi in _meshes:
			mi.layers = REFLECTION_LAYER if on else (1 if plain else BODY_LAYERS)


signal dressed

var look := {}
var wears: Array = []            # what the creator put on you, see kit.gd
var m := {}                      # CutOut.measures
var high := Half.new()
var low := Half.new()
var arms: Array[Half] = [Half.new(), Half.new()]  # left, right
var hands: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]
var want := [{}, {}]             # in its own space: {"at", "turned", "grip"}
var speed := 0.0
var backward := false
var tuck := 0.0                  # in the air
var nod := 0.0                   # where the head looks: up and down
var aside := 0.0                 # and to the side
var busy := 0                    # pieces that are still being cut

var _bones := {}                 # "head", "arm-", "arm+" ... -> Node3D
var _worn := {}                  # slot -> {"key", "meshes": [[half, mesh]]}
var _walk := 0.0
var _time := 0.0
var _next_blink := 2.0
var _is := [{"at": Vector3(-0.3, 0.7, 0), "turned": Quaternion.IDENTITY, "grip": 0.0}, {"at": Vector3(0.3, 0.7, 0), "turned": Quaternion.IDENTITY, "grip": 0.0}]
var _doing := ""
var _did := 0.0


func _init() -> void:
	low.vivid = 0.9
	high.vivid = 0.9
	for half: Half in [high, low] + arms:
		half.grain = GRAIN
		add_child(half)
		if half in arms:
			half.vivid = 0.9
	for row: Array in [["chest", high, ""], ["head", high, "chest"], ["eyes", high, "head"], ["back", high, "chest"], ["hips", low, ""], ["tail", low, "hips"]]:
		_bones[row[0]] = _joint(row[1] if row[2] == "" else _bones[row[2]])
	for i in 2:
		var s := "-" if i == 0 else "+"
		_bones["leg" + s] = _joint(low)
		_bones["shin" + s] = _joint(_bones["leg" + s])
		_bones["foot" + s] = _joint(_bones["shin" + s])
		for bone: String in ["arm", "fore", "hand"]:
			_bones[bone + s] = _joint(arms[i])
	look = Looks.plain() # nothing is cut yet
	_measure()


func _joint(at: Node3D) -> Node3D:
	var n := Node3D.new()
	at.add_child(n)
	return n


# --- Dressing ----------------------------------------------------------------------------------------

## Only what is different from before is cut anew. at_once: nobody has to wait for it, but the game does.
func put_on(to: Dictionary, at_once := false) -> void:
	look = to.duplicate(true)
	_measure()
	for slot: String in Looks.KINDS:
		_dress(slot, at_once)
	_dress("wears", at_once)


## Every joint at its place.
func _measure() -> void:
	m = CutOut.measures(look.form)
	_bones.chest.position = Vector3(0, m.waist, 0)
	_bones.head.position = Vector3(0, m.neck - m.waist, 0)
	_bones.eyes.position = Vector3(0, roundi(CutOut.head_of(look).at.y / CutOut.U) * CutOut.U, 0)
	_bones.back.position = Vector3(0, m.torso * 0.86, m.half.z)
	_bones.hips.position = Vector3(0, m.hip, 0)
	_bones.tail.position = Vector3(0, 0.0, m.half.z * 0.8)
	for i in 2:
		var s := "-" if i == 0 else "+"
		_bones["leg" + s].position = Vector3((-1.0 if i == 0 else 1.0) * m.hip_x, m.hip - 0.02, 0)
		_bones["shin" + s].position = Vector3(0, -m.thigh, 0)
		_bones["foot" + s].position = Vector3(0, -m.shin + 0.09, 0)
	var wide: float = m.half.x + 0.5
	high.bounds = AABB(Vector3(-wide, m.waist - 0.45, -0.55), Vector3(wide * 2.0, m.tall - m.waist + 0.85, 1.25))
	low.bounds = AABB(Vector3(-0.36, -0.06, -0.55), Vector3(0.72, m.hip + 0.16, 1.2))


## Everything the shape of a slot depends on.
func _key(slot: String) -> String:
	if slot == "wears":
		return var_to_str([wears, look.form])
	var d := look
	var all := [d.parts[slot], d.form, d.parts.skin]
	if slot in FACE or slot in ON_HEAD:
		all.append(d.parts.head.kind)
		all.append(d.parts.head.get("model", {}).get("name", "") if d.parts.head.kind == "model" else "")
	if slot == "print":
		all.append(d.parts.top.kind)
	return var_to_str(all)


func _dress(slot: String, at_once: bool) -> void:
	var key := _key(slot)
	if _worn.has(slot) and _worn[slot].key == key:
		return
	if not _worn.has(slot):
		_worn[slot] = {"meshes": []}
	_worn[slot].key = key
	if VoxelPiece.skip_meshes:
		return
	var now := look
	var also := wears.duplicate(true)
	var work := func() -> Array:
		var out := []
		for piece: Dictionary in _all_of(slot, now, also):
			var mesh := CutOut.mesh_of(piece)
			if not mesh.is_empty():
				out.append([piece.bone, piece.side, mesh])
		return out
	if at_once:
		_wear(slot, key, work.call())
		return
	busy += 1
	var me := get_instance_id()
	FineSkin._todo.append_array([work, func(made: Array) -> void:
		var it := instance_from_id(me) as Figure
		if it and not it.is_queued_for_deletion():
			it.busy -= 1
			it._wear(slot, key, made)
			if it.busy == 0:
				it.dressed.emit()])
	FineSkin._next()


static func _all_of(slot: String, now: Dictionary, also: Array) -> Array:
	if slot != "wears":
		return CutOut.pieces(slot, now)
	var out := []
	var size := CutOut.measures(now.form)
	for w: Dictionary in also:
		var half := Vector3(w.size[0], w.size[1], w.size[2]) * 0.5
		var at := Vector3(w.spot[0], w.spot[1], w.spot[2])
		var bone: String = w.where
		match bone:
			"head": at += CutOut.head_of(now).at
			"back": at += Vector3(0, -size.torso * 0.3, 0.02)
			"hand": at += Vector3(0, 0, -0.045)
			"foot": at += Vector3(0, -0.035, -0.05)
		var one := CutOut.Cells.new().box(at - half, at + half, CutOut.A)
		for side: float in [1.0, -1.0] if bone in CutOut.PAIRS else [0.0]:
			var cells := {}
			for c: Vector3i in one.c:
				cells[c if side >= 0.0 else Vector3i(-1 - c.x, c.y, c.z)] = one.c[c]
			var color := Color(w.color)
			out.append({"bone": bone, "side": side, "cells": cells, "colors": [color, color, color, color, color, color] as Array[Color]})
	return out


func _wear(slot: String, key: String, made: Array) -> void:
	if _worn[slot].key != key:
		return # it's already something else again
	for old: Array in _worn[slot].meshes:
		old[0].drop(old[1])
	_worn[slot].meshes = []
	for piece: Array in made:
		var bone: String = piece[0] + ({1.0: "+", -1.0: "-"}.get(piece[1], "") as String)
		var fist := false
		if piece[0] == "fist":
			bone = "hand" + bone.right(1)
			fist = true
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, piece[2])
		var half: Half = high
		if piece[0] in ["leg", "shin", "foot", "hips", "tail"]:
			half = low
		elif piece[0] in ["arm", "fore", "hand", "fist"]:
			half = arms[0 if piece[1] < 0.0 else 1]
		var mi := half.put(_bones[bone], mesh)
		if slot == "hands":
			mi.set_meta("fist", fist)
		_worn[slot].meshes.append([half, mi])
	_fit(slot)


## Bigger, higher, further out, turned: around the middle of where it is.
func _fit(slot: String) -> void:
	if slot in ["wears", "skin", "top", "print", "legs", "hands"]:
		return
	var p: Dictionary = look.parts[slot]
	var h := CutOut.head_of(look)
	for row: Array in _worn[slot].meshes:
		var mi: MeshInstance3D = row[1]
		var box := mi.get_aabb()
		var mid := box.get_center()
		match slot:
			"hat", "ears", "hair": mid = Vector3(0, h.at.y + h.half.y * (0.6 if slot != "ears" else 0.0), 0)
			"back", "tail", "head", "shoes", "neck": mid = Vector3(0, 0, 0)
		var out := Vector3(0, p.up * 0.5, -p.out * 0.5 if not slot in ["back", "tail"] else p.out * 0.5)
		mi.transform = Transform3D(Basis.IDENTITY, mid + out) * Transform3D(Basis(Vector3.UP, p.turn * PI) * Basis.from_scale(Vector3.ONE * p.size), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -mid)


# --- Moving ----------------------------------------------------------------------------------------------

## "wave", "cheer", "hop", "look": something it does once.
func act(what: String) -> void:
	_doing = what
	_did = 0.0


func pose(delta: float, stride: float) -> void:
	_time += delta
	_walk = fposmod(_walk + (-speed if backward else speed) * delta * PI / stride, TAU)
	var much := clampf(speed / 2.0, 0.0, 1.0) * (1.0 - tuck)
	var swing := sin(_walk) * (0.5 if speed < 4.0 else 0.8) * much
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var s := "-" if i == 0 else "+"
		_bones["leg" + s].rotation.x = swing * side + tuck * (0.75 if i == 0 else 0.35)
		var bent: float = -maxf(cos(_walk) * side, 0.0) * 0.9 * clampf(speed / 3.0, 0.0, 1.0) * (1.0 - tuck) - tuck * (1.1 if i == 0 else 0.7)
		_bones["shin" + s].rotation.x = bent
		_bones["foot" + s].rotation.x = -(bent + _bones["leg" + s].rotation.x) * 0.45
	var fast := smoothstep(4.0, 5.4, speed) * (1.0 - tuck)
	var hop := 0.0
	var wants: Array = [want[0], want[1]]
	want = [{}, {}]
	if _doing != "":
		_did += delta
		if _did > (1.9 if _doing == "wave" else 1.3):
			_doing = ""
		elif _doing == "wave" and wants[1].is_empty():
			var t := smoothstep(0.0, 0.25, _did) * (1.0 - smoothstep(1.6, 1.9, _did))
			wants[1] = {"at": _hangs(1, 0.0).lerp(Vector3(m.shoulder.x + 0.2 + sin(_did * 11.0) * 0.07, m.waist + m.shoulder.y + 0.3, -0.12), t), "turned": Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)).rotated(Vector3.BACK, -sin(_did * 11.0) * 0.3) if t > 0.4 else _down(1), "grip": 0.0}
		elif _doing == "cheer":
			hop = absf(sin(_did * 7.0)) * 0.12 * (1.0 - smoothstep(0.9, 1.3, _did))
			for i in 2:
				var side := -1.0 if i == 0 else 1.0
				if wants[i].is_empty() and _did < 1.1:
					wants[i] = {"at": Vector3(side * (m.shoulder.x + 0.12), m.waist + m.shoulder.y + 0.42, -0.02), "turned": Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)), "grip": 1.0}
		elif _doing == "hop":
			hop = sin(clampf(_did / 0.45, 0.0, 1.0) * PI) * 0.16
	var breath := sin(_time * 1.7) * 0.004
	var step := absf(sin(_walk)) * 0.02 * much
	_bones.hips.position.y = m.hip - step + hop
	for s: String in ["-", "+"]:
		_bones["leg" + s].position.y = m.hip - 0.02 - step + hop
	_bones.chest.position.y = m.waist + breath - step + hop
	_bones.chest.rotation = Vector3(-0.05 * much - 0.12 * fast, -swing * 0.16, 0)
	var glance := sin(_time * 0.43) * sin(_time * 0.17 + 1.0) * 0.22 * (1.0 - much)
	_bones.head.rotation = Vector3(clampf(nod, -0.8, 0.8) * 0.75 + 0.1 * fast, clampf(aside, -1.1, 1.1) + glance + swing * 0.12, 0)
	_next_blink -= delta
	if _next_blink < -BLINK:
		_next_blink = 1.5 + 3.5 * absf(sin(_time * 12.9))
	_bones.eyes.scale.y = 0.12 if _next_blink < 0.0 else 1.0
	_bones.tail.rotation = Vector3(0.1 * sin(_time * 1.1) + 0.3 * clampf(speed / 5.0, 0.0, 1.0), 0.32 * sin(_time * 1.6 + _walk * 0.5), 0)
	var flap: float = {"wings": 0.13, "bat wings": 0.13, "butterfly": 0.25}.get(look.parts.back.kind, 0.0)
	_bones.back.rotation = Vector3(-(0.55 * clampf(speed / 6.0, 0.0, 1.0) + 0.35 * tuck) if look.parts.back.kind == "cape" else 0.0, 0, 0)
	_bones.back.scale = Vector3(1.0 - flap * (0.5 + 0.5 * sin(_time * (1.8 + 6.0 * tuck))), 1, 1)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var w: Dictionary = wants[i]
		if w.is_empty():
			var at := _hangs(i, swing)
			var turned := _down(i)
			if fast > 0.0:
				at = at.lerp(Vector3(side * (m.shoulder.x + 0.02), m.waist + m.torso * 0.5 + swing * side * 0.1, -0.24 - swing * side * 0.22), fast)
				turned = Basis(turned.get_rotation_quaternion().slerp(Basis.from_euler(Vector3(0.7, side * 0.3, side * -1.3)).get_rotation_quaternion(), fast))
			w = {"at": at + Vector3(0, breath + hop, 0), "turned": turned, "grip": 0.3 + 0.7 * fast, "quick": 18.0}
		var near := 1.0 - exp(-float(w.get("quick", 13.0)) * delta)
		var now: Dictionary = _is[i]
		now.at = now.at.lerp(w.at, near)
		now.turned = now.turned.slerp((w.turned as Basis).orthonormalized().get_rotation_quaternion(), near)
		now.grip = lerpf(now.grip, w.grip, near)
		_bend(i, now)


func _hangs(i: int, swing: float) -> Vector3:
	var side := -1.0 if i == 0 else 1.0
	var s := -swing * side
	return Vector3(side * (m.shoulder.x + 0.035 + m.arm * 0.4), m.waist + m.shoulder.y - (m.upper + m.fore) * 0.97 + absf(s) * 0.05, -0.02 + s * 0.36)


## Fingers down, thumb to the front.
func _down(i: int) -> Basis:
	var side := -1.0 if i == 0 else 1.0
	return Basis(Vector3(0, 0, side), Vector3(side, 0, 0), Vector3(0, 1, 0))


func _bend(i: int, now: Dictionary) -> void:
	var side := -1.0 if i == 0 else 1.0
	var s := "-" if i == 0 else "+"
	var chest: Transform3D = _bones.chest.transform
	var shoulder: Vector3 = chest * Vector3(side * m.shoulder.x, m.shoulder.y, 0)
	var way: Vector3 = now.at - shoulder
	var far := maxf(way.length(), 0.03)
	var a: float = m.upper
	var b: float = m.fore
	var more := maxf(1.0, far / ((a + b) * 0.995)) # it gets longer when it has to
	a *= more
	b *= more
	var along := clampf((a * a - b * b + far * far) / (2.0 * far), -a, a)
	var out := Vector3(side * 0.55, -0.7, 0.45)
	var dir := way / far
	var off := (out - dir * out.dot(dir)).normalized() * sqrt(maxf(a * a - along * along, 0.0))
	var elbow: Vector3 = shoulder + dir * along + off
	arms[i].position = Vector3.ZERO
	_lay(_bones["arm" + s], shoulder, elbow, m.upper)
	_lay(_bones["fore" + s], elbow, now.at, m.fore)
	_bones["hand" + s].transform = Transform3D(Basis(now.turned as Quaternion), now.at)
	for mi: Node in _bones["hand" + s].get_children():
		if mi.has_meta("fist"):
			mi.visible = mi.get_meta("fist") == (now.grip > 0.55)
	arms[i].bounds = AABB(shoulder, Vector3.ZERO).expand(elbow).expand(now.at).expand(now.at - Basis(now.turned as Quaternion).z * 0.17).grow(0.13)
	hands[i] = global_transform * _bones["hand" + s].transform if is_inside_tree() else _bones["hand" + s].transform


## Its pieces hang down from the joint.
static func _lay(bone: Node3D, from: Vector3, to: Vector3, long: float) -> void:
	var d := to - from
	var n := d.normalized()
	var up := Vector3.RIGHT.cross(n)
	if up.length() < 0.2:
		up = Vector3.FORWARD
	bone.transform = Transform3D(Basis.looking_at(n, up.normalized()) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1, maxf(d.length() / long, 0.05), 1)), from)


## As your own eyes see you: no head, no chest, but legs and arms. The floor still shows all of you.
func from_inside(on: bool) -> void:
	high.only_in_the_floor(on)


func _exit_tree() -> void:
	busy = 0
