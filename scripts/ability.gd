class_name Ability
extends RefCounted
## Something an animal wished it could do, and somebody wrote for it. Every ability is one small script that extends
## this. What it may use is in kit.gd, how to write one in data/creator_guide.md.

var kit: Kit


## Called once, when somebody starts doing it.
func start() -> void:
	pass


## Called all the time until it returns true.
func tick(_delta: float) -> bool:
	return true


## Called at the end, whatever the reason.
func stop() -> void:
	pass
