class_name PlayerBody
extends SoftThing
## The player's own body. You only ever see it as your reflection in the floor.

var speed := 0.0

var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _walk := 0.0


func _ready() -> void:
	reflection_only = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	_box(self, Vector3(0, 0.95, 0), Vector3(0.42, 0.6, 0.24), 8.0, auto_paint(rng, "bone", 1))
	_box(self, Vector3(0, 1.47, 0), Vector3(0.34, 0.36, 0.32), 8.0, auto_paint(rng, "bone", 0))
	for side: float in [-1.0, 1.0]:
		var leg := _pivot(self, Vector3(side * 0.11, 0.7, 0))
		_box(leg, Vector3(0, -0.35, 0), Vector3(0.17, 0.7, 0.2), 8.0, auto_paint(rng, "bone", 3))
		_legs.append(leg)
		var arm := _pivot(self, Vector3(side * 0.28, 1.2, 0))
		_box(arm, Vector3(0, -0.26, 0), Vector3(0.12, 0.56, 0.14), 8.0, auto_paint(rng, "bone", 1))
		_arms.append(arm)
	bounds = AABB(Vector3(-0.45, 0, -0.45), Vector3(0.9, 1.7, 0.9))
	vivid = 0.4
	super()


func _process(delta: float) -> void:
	_walk = fmod(_walk + speed * delta * 3.2, TAU)
	var swing := sin(_walk) * 0.5 * clampf(speed / 2.0, 0.0, 1.0)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		_legs[i].rotation.x = swing * side
		_arms[i].rotation.x = -swing * side * 0.8
