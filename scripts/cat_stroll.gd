class_name CatStroll
extends Node
## Placeholder behaviour: the cat strolls about, rests, and looks at you when you're near.
## Its real mind (feelings, ideas, building) replaces this in the next steps.

const SPEED := 1.3
const ROAM := 4.5     # how far from its starting place it goes, in metres
const PERSONAL_SPACE := 1.5
const BODY_RADIUS := 0.6

var active := true
var player: Node3D

var _home := Vector3.ZERO
var _target := Vector3.ZERO
var _velocity := Vector3.ZERO
var _walking := false
var _timer := 6.0

@onready var cat: MewCat = get_parent()


func _ready() -> void:
	_home = cat.position
	# Keeps the player from walking through it. Collision layer 4 is only for this.
	var solid := AnimatableBody3D.new()
	solid.sync_to_physics = false
	solid.collision_layer = 4
	solid.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.7, 1.9, 1.5)
	shape.position = Vector3(0, 0.95, -0.1)
	solid.add_child(shape)
	cat.add_child.call_deferred(solid)


func _process(delta: float) -> void:
	_timer -= delta
	var goal := Vector3.ZERO
	if active and _walking:
		var to := _target - cat.position
		if to.length() < 0.25 or _timer < 0.0 or _player_in_the_way(to):
			_rest()
		else:
			goal = to.normalized() * SPEED
	elif active and _timer < 0.0:
		_choose_place()
	# It turns first and only walks the way it faces, so it never slides sideways.
	if goal != Vector3.ZERO:
		var facing := atan2(-goal.x, -goal.z)
		cat.rotation.y = lerp_angle(cat.rotation.y, facing, 1.0 - exp(-2.5 * delta))
		goal = -cat.global_basis.z * SPEED * maxf(-cat.global_basis.z.dot(goal.normalized()), 0.0)
	_velocity = _velocity.lerp(goal, 1.0 - exp(-5.0 * delta))
	cat.position += _velocity * delta
	cat.speed = _velocity.length()
	cat.look_target = Vector3.INF
	if player and cat.position.distance_to(player.position) < 6.0:
		cat.look_target = player.position + Vector3(0, 1.5, 0)


func _rest() -> void:
	_walking = false
	_timer = randf_range(4.0, 11.0)


func _choose_place() -> void:
	for i in 12:
		var spot := _home + Vector3(randf_range(-ROAM, ROAM), 0, randf_range(-ROAM, ROAM))
		var way := spot - cat.position
		if way.length() > 1.5 and not _player_in_the_way(way) and _is_clear(way):
			_target = spot
			_walking = true
			_timer = way.length() / SPEED + 4.0
			return
	_rest()


func _is_clear(way: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = SphereShape3D.new()
	query.shape.radius = BODY_RADIUS
	query.transform.origin = cat.global_position + Vector3(0, BODY_RADIUS + 0.05, 0)
	query.motion = way + way.normalized() * 0.6 # room for its head
	query.collision_mask = 1
	return cat.get_world_3d().direct_space_state.cast_motion(query)[0] > 0.999


func _player_in_the_way(way: Vector3) -> bool:
	if player == null:
		return false
	var to := player.position - cat.position
	return to.length() < PERSONAL_SPACE and to.normalized().dot(way.normalized()) > 0.2
