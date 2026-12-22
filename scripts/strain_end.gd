extends Node
## Tells Strain that everything in this frame has run.

var strain: Strain


func _process(_delta: float) -> void:
	strain.frame_done()
