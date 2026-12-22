@tool
class_name ComputerLights
extends SoftThing
## The big computer's bars of light. They go through the same filter as the cat and wear its colors.

const COLORS := ["9be1d2", "4d86c4", "b4da84", "dcd277", "de8660", "d8468a", "a868c4", "dea2df", "e08cb0", "7fd8dc", "e27c5a", "5b7fd0"]


## Adds a bar from one point to another, with patches of color along it.
func bar(from: Vector3, to: Vector3, thick: float) -> void:
	_seed += 1.0
	var long := from.distance_to(to)
	var box := BoxMesh.new()
	box.size = Vector3(thick, long, thick)
	var first := int(_seed * 5.0)
	var patches := []
	var count := clampi(roundi(long / 0.55), 2, 9)
	for i in count:
		var at := (i + 0.5) / count * 2.0 - 1.0
		patches.append([Vector3(0, at, 0), Vector3(1.4, (0.7 + 0.5 * fposmod(i * 0.618 + _seed * 0.37, 1.0)) / count, 1.4), COLORS[(first + i * 5) % COLORS.size()]])
	var along := (to - from).normalized()
	var pivot := _pivot(self, (from + to) * 0.5)
	var side := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
	pivot.basis = Basis(side, along, side.cross(along))
	_add_painted(pivot, Vector3.ZERO, box, [COLORS[first % COLORS.size()], patches], AABB())
