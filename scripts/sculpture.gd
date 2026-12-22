class_name Sculpture
extends SoftThing
## A few hand-made things for testing the look. The cat will make its own in step 2.

@export_enum("mushroom", "lighthouse", "fish") var kind := "mushroom"
@export var paint_seed := 1
@export var height := 1.0

# Parts as [centre, size, place in the palette]. About one unit tall; y = 0 is the ground.
const PARTS := {
	"mushroom": [
		[Vector3(0, 0.26, 0), Vector3(0.26, 0.52, 0.26), 4],
		[Vector3(0, 0.56, 0), Vector3(0.86, 0.2, 0.86), 7],
		[Vector3(0, 0.74, 0), Vector3(0.64, 0.24, 0.64), 6],
		[Vector3(0, 0.9, 0), Vector3(0.34, 0.16, 0.34), 5],
		[Vector3(0.24, 0.1, 0.16), Vector3(0.12, 0.2, 0.12), 3],
		[Vector3(0.24, 0.22, 0.16), Vector3(0.26, 0.1, 0.26), 9],
	],
	"lighthouse": [
		[Vector3(0, 0.05, 0), Vector3(0.5, 0.1, 0.5), 1],
		[Vector3(0, 0.22, 0), Vector3(0.34, 0.28, 0.34), 7],
		[Vector3(0, 0.44, 0), Vector3(0.29, 0.2, 0.29), 4],
		[Vector3(0, 0.61, 0), Vector3(0.24, 0.18, 0.24), 9],
		[Vector3(0, 0.72, 0), Vector3(0.36, 0.05, 0.36), 0],
		[Vector3(0, 0.81, 0), Vector3(0.2, 0.15, 0.2), 5],
		[Vector3(0, 0.92, 0), Vector3(0.28, 0.08, 0.28), 6],
	],
	"fish": [
		[Vector3(0, 0.55, 0), Vector3(0.95, 0.5, 0.26), 1],
		[Vector3(-0.42, 0.55, 0), Vector3(0.3, 0.3, 0.22), 2],
		[Vector3(0.6, 0.55, 0), Vector3(0.2, 0.22, 0.14), 10],
		[Vector3(0.76, 0.7, 0), Vector3(0.2, 0.32, 0.12), 9],
		[Vector3(0.76, 0.4, 0), Vector3(0.2, 0.32, 0.12), 7],
		[Vector3(0.05, 0.86, 0), Vector3(0.36, 0.18, 0.1), 5],
		[Vector3(0, 0.16, 0), Vector3(0.1, 0.32, 0.1), 0],
	],
}


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = paint_seed
	for part: Array in PARTS[kind]:
		_seed = rng.randf() * 50.0
		_box(self, part[0] * height, part[1] * height, 24.0, auto_paint(rng, part[2]))
	super()
